#!/usr/bin/env bash
#
# side scrolling platformer in bash
# -- aarav r

if [ -z "${BASH_VERSION:-}" ]; then echo "Please run with bash: bash $0" >&2; exit 1; fi
if (( BASH_VERSINFO[0] < 4 )); then echo "bashdash needs bash 4 or newer." >&2; exit 1; fi

export LC_NUMERIC=C

# turntables
MAPH=18 # rows per level
GRAV=3 # tenths of row per frame^2
JUMPV=18 # jump impulse
MAXFALL=12
VMAX=8
FRAME_US=50000
NLEVELS=3
HSFILE="${HOME:-.}/.bashdash_hiscore"

#characters
UTF=0
#use LC_ALL, else LC_CTYPE, else LANG, else ""
case "${LC_ALL:-${LC_CTYPE:-${LANG:-}}}" in *[Uu][Tt][Ff]-8*|*[Uu][Tt][Ff]8*) UTF=1 ;; esac
if ((UTF)); then
    G_DIRT='█' G_GRASS='█' G_PLAT='▀' G_COIN='●' G_SPIKE='▲' G_LAVA1='≈' G_LAVA2='~'
    G_POLE='|' G_FLAG='▶' G_EN1='Ж' G_EN2='ж' G_PLAYER='@' G_CLOUD='░' G_HEART='♥'
    HINT='←/→ move    ↑/Space jump    ↓ stop    P pause    Q quit'
else
    G_DIRT='#' G_GRASS='#' G_PLAT='=' G_COIN='o' G_SPIKE='^' G_LAVA1='~' G_LAVA2='-'
    G_POLE='|' G_FLAG='>' G_EN1='M' G_EN2='W' G_PLAYER='@' G_CLOUD=':' G_HEART='*'
    HINT='A/D move    W/Space jump    S stop    P pause    Q quit'
fi
# color replacements
R_DIRT=$'\e[0;33m'$G_DIRT
R_GRASS=$'\e[0;92m'$G_GRASS
R_PLAT=$'\e[0;96m'$G_PLAT
R_COIN=$'\e[0;1;93m'$G_COIN
R_SPIKE=$'\e[0;97m'$G_SPIKE
R_LAVA1=$'\e[0;91m'$G_LAVA1
R_LAVA2=$'\e[0;31m'$G_LAVA2
R_POLE=$'\e[0;37m'$G_POLE
R_FLAG=$'\e[0;1;92m'$G_FLAG
R_EN1=$'\e[0;1;95m'$G_EN1
R_EN2=$'\e[0;1;95m'$G_EN2
R_PLAYER=$'\e[0;1;96m'$G_PLAYER
R_CLOUD=$'\e[0;2;37m'$G_CLOUD

# level functions
# new level is array map, one string in row and one char per tile
lvl_new(){ #width, name
    LW=$1 LNAME=$2
    local b r
    printf -v b '%*s' "$LW" ''
    map=()
    # fill row with blanks
    for ((r = 0; r < MAPH; r++)); do
        map[r]=$b
    done
}
put(){ #row, col, string
    # if this is painful for you to read, imagine how painful it was for me to write
    local s=${map[$1]:0:$2}$3${map[$1]:$2+${#3}}
    map[$1]=${s:0:LW}
}
#fills certain rectangle with one character
rect(){ #r1,c1,r2,c2
    local r s
    printf -v s '%*s' $(($4 - $2 + 1)) ''
}
#create basic stuff
ground(){ rect 16 "$1" 17 "$2" '#'; } #two rows from column $1 to column $2
lava(){ rect 16 "$1" 17 "$2" '~'; }
cloud(){ put "$1" $(($2 + 1)) "cccc"; put $(($1 + 1)) "$2" "cccccc"; }

# level data
level_1(){
    lvl_new 160 "/home/sweet/home"
    cloud 2 10; cloud 3 42; cloud 1 76; cloud 2 108; cloud 3 138
    ground 0 44; ground 48 70; ground 74 100; ground 105 159
    put 15 3 P
    put 15 10 "o o o"
    put 12 14 "====="; put 11 15 "o o o"
    rect 14 24 15 28 '#'; put 13 25 "ooo"
    put 15 34 E
    put 11 36 "======"; put 10 37 "oooo"
    put 13 45 "ooo"
    put 15 52 E
    put 12 58 "====="; put 8 64 "====="; put 7 65 "ooo"
    put 15 64 "^^"
    rect 13 78 15 80 '#'; put 15 86 E; put 12 85 "o o o"; rect 13 93 15 95 '#'
    put 12 98 "========"; put 11 99 "o o o o"
    put 15 112 E
    put 12 117 "====="; put 11 118 "ooo"
    put 15 120 "^^^"
    rect 15 126 15 135 '#'; rect 14 128 15 135 '#'; rect 13 130 15 135 '#'; rect 12 132 15 135 '#'
    put 11 133 "ooo"
    rect 5 146 15 146 '|'; put 5 147 F
}

level_2(){
    lvl_new 170 "System Conquest"
    # will write later, going to write physics engine first
}

level_3(){
    lvl_new 180 "Into the Linuxverse"
    # will write later, going to write physics engine first
}

# pulls spawns out of the map and turns ground top (#) into grass (T)
lvl_finish(){
    local r c line pre above out ch
    EX=() EY=() ED=() EA=() # x,y, direction, alive
    SX=1 SY=0
    for ((r = 0; r < MAPH; r++)); do
        line=${map[r]}
        while [[ $line == *E* ]]; do # check if line has enemy anywhere in it
            pre=${line%%E*}; c=${#pre} # %%E* cuts off first E and everything after so length of what is left is in the E column
            EX+=("$c"); EY+=("$r"); ED+=(-1); EA+=(1)
            line=$pre' '${line:c+1} # rebuild row with space where e was
        done
        if [[ $line == *p* ]]; then
            pre=${line%%P*}; SX=${#pre}; SY=$r
            line=$pre' '${line:SX+1}
        fi
        map[r]=$line
    done
    # walk rows bottom up, # with no # on top becomes grass (T)
    for ((r = MAPH - 1; r >= 1; r--)); do
        line=${map[r]}
        [[ $line == *'#'* ]] || continue
        above=${map[r-1]} out=
        for ((c = 0; c < LW; c++)); do
            ch=${line:c:1} # single character at column c
            [[ $ch == '#' && ${above:c:1} != '#' ]] && ch=T
            out+=$ch
        done
        map[r]=$out
    done
}

load_level(){
    "level_$LEVEL"
    lvl_finish
    px=$((SX * 10)) py=$((SY * 10)) # tile to fixed point tenths
    vx=0 vy=0 dir=0 hold=0 jbuf=0 coyote=0 grounded=0 tick=0
    RESULT=
}
# -- physics --
# i'm so scared
# stack overflow says functions can't return strings cheaply
# tile() writes answer to global variable TL
tile(){ #col, row
    if (( $2 < 0 || $2 >= MAPH || $1 < 0 || $1 >= LW )); then #outside of map is just empty
        TL=' '
    else
        TL=${map[$2]:$1:1}
    fi
}

update(){
    local pc top bot nx nc ny r i ex ey blk target acc
    ((tick++))
    pc=$((px / 10)) # column player is in

    # ground collision logic
    grounded=0
    if ((py % 10 == 0 && vy >= 0)); then # check if exactly aligned to row
        tile "$pc" $((py / 10 + 1))
        [[ $TL == [#T=] ]] && grounded=1
    fi
    # coyote basically you can still jump for a little bit after walking off ledge
    if ((grounded)); then coyote=4; elif ((coyote > 0)); then ((coyote--)); fi

    # buffered jump to make game easier
    if ((jbuf > 0)); then
        if ((coyote > 0)); then vy=-JUMPV jbuf=0 coyote=0 grounded=0 # negative vy is moving up
        else ((jbuf--)); fi
    fi

    # horizonal expected position / intent -> velocity
    target=0
    if ((hold > 0)); then
        ((hold--))
        target=$((dir * VMAX))
    fi
    acc=$((grounded ? 3 : 2)) # 3 is on ground, 2 is in air
    # push vx to target by acc each frame
    if ((vx < target)); then ((vx += acc)); ((vx > target)) && vx=$target
    elif ((vx > target)); then ((vx -= acc)); ((vx < target)) && vx=$target
    fi

    # horizontal wall collision
    if ((vx != 0)); then
        nx=$((px + vx))
        ((nx < 0)) && nx=0 # clamp to left
        ((nx > LW * 10 - 10)) && nx=$((LW * 10 - 10)) # clamp to right
        nc=$((nx / 10))
        if ((nc != pc)); then
            top=$((py / 10)) bot=$(((py + 9) / 10)) blk=0 # 1 or 2 rows player overlaps
            tile "$nc" "$top"; [[ $TL == [#T] ]] && blk=1
            if ((!blk && bot != top)); then tile "$nc" "$bot"; [[ $TL == [#T] ]] && blk=1; fi
            if ((blk)); then
                # hitting a wall, stop flush against side
                if ((vx > 0)); then nx=$((nc * 10 - 1)); else nx=$(((nc + 1) * 10)); fi
                vx=0
            fi
        fi
        px=$nx pc=$((px / 10))
    fi

    #vertical movement
    if ((!grounded)); then
        ((vy += GRAV))
        ((vy > MAXFALL)) && vy=$MAXFALL
    fi
    if ((vy > 0)); then # falling, check every row that the player passes through
        ny=$((py + vy))
        for ((r = (py + 9) / 10 + 1; r <= (ny + 9) / 10; r++)); do
            tile "$pc" "$r"
            # land on ground or platform
            if [[ $TL == [#T=] ]]; then ny=$(((r - 1) * 10)) vy=0; break; fi
        done
        py=$ny
    elif ((vy < 0)); then #rising/jumping check every row
        ny=$((py + vy))
        ((ny < 0)) && ny=0 vy=0
        for ((r = py / 10 -1; r >= ny / 10; r--)); do
            tile "$pc" "$r"
            # you can jump through =
            if [[ $TL == [#T] ]]; then ny=$(((r + 1) * 10)) vy=0; break; fi
        done
        py=$ny
    fi

    if ((py / 10 >= MAPH)); then RESULT=dead; return; fi # fell off bottom

    # touching tiles
    top=$((py / 10)) bot=$(((py + 9) / 10))
    for r in "$top" "$bot"; do
        tile "$pc" "$r"
        case $TL in
            o) put "$r" "$pc" ' '
                ((score += 10, coins++))
                if ((coins >= nextlife)); then ((lives++, nextlife += 50)); fi ;;
            '^'|'~') RESULT=dead; return ;;
            '|'|F) RESULT=clear; return ;;
        esac
        ((top == bot)) && break
    done

    # updating enemies
    for i in "{!EX[@]}"; do
        ((EA[i])) || continue
        ex=${EX[i]} ey=${EY[i]}
        if ((tick % 3 == 0)); then
            nx=$((ex + ED[i]))
            tile "$nx" "$ey"; w=$TL #what's in front on enemy
            tile "$nx" $((ey + 1)) # what's under what's in front (TL)
            # turn around
            if ((nx < 0 || nx >= LW)) || [[ $w == [#T] || $w == '^' || $w == '~' || $w == '|' || $TL != [#T=] ]]; then
                ED[i]=$((-ED[i]))
            else
                EX[i]=$nx ex=$nx
            fi
        fi
        if ((ex == pc && (ey == top || ey == bot))); then
            if ((vy > 0 && py < ey * 10)); then
                EA[i]=0 vy=-12
                ((jbuf > 0)) && vy=-JUMPV
                ((score += 100))
            else
                RESULT=dead; return
            fi
        fi
    done
}

# rendering
render(){
    # camera stays 1/3 of the way across
    local camx=$((px / 10 - VW /3))
    local maxc=$((LW - VW))
    ((camx > maxc)) && camx=$maxc
    ((camx < 0)) && camx=0
    local -a view
    for ((r = 0; r < MAPH; r++)); do view[r]=${map[r]:camx:VW}; done
    for i in "${!EX[@]}"; do
        ((EA[i])) || continue
        c=$((EX[i] - camx))
        ((c < 0 || c >= VW)) && continue
        r=${EY[i]}
        view[r]=${view[r]:0:c}E${view[r]:c+1}
    done
    pr=$(((py + 5) / 10)) c=$((px / 10 - camx))
    if ((pr >=))
}