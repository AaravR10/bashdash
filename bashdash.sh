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
