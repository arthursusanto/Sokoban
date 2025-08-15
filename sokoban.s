# HOW TO PLAY:
#   1. Press Compile and Load (F5) at the top of the editor window.
#	2. Press Continue (F3) at the top of the page.
#	3. Follow instructions in the terminal on the right-hand side of the screen.

.data
gridsize:   .byte 8,8
whosturn:   .byte 1
numplayers: .byte 1

# starting locations for all players
player:     .byte 0,0
box:        .byte 0,0
target:     .byte 0,0

.align 4
outputinvalid: .string "That move was invalid! \n"
outputvalid: .string "Move successful! \n"
outputcurrentplayer: .string "Player "
outputplayerwin: .string "Congratulations! Player "
outputplayerwin2: .string " has beat the puzzle! \n"
outputleaderboard:.string ", beating the puzzle in "
outputleaderboard2: .string " moves. \n"
outputleaderboard3: .string "The leaderboard is as follows: \n"
outputgamewin: .string "Congratulations to the winner, player "
outputgamewin2: .string "! \n"
outputbadinput: .string "Invalid input! Please try entering your input again. \n"

outputgamefinish: .string "Thank you for playing! \nIf you would like to play again, please press the \"Reload\" button \nat the top of your screen, then click the \"Continue\" button.\nOr, if you're done, simply close the tab in your browser to exit. \n"

promptboardsizex:.string "How many units wide would you like the board to be? (must be 3 or more) \n"
promptboardsizey:.string "How many units tall would you like the board to be? (must be 3 or more) \n"
promptnumplayers: .string "How many users would like to play? (must be 1 or more) \n"
promptmove: .string ", enter a direction to move in (w, a, s, d), or restart the current board (r): \n"
promptpotentialreplay: .string "Would you like to see any user game replays? (y/n) \n"
promptnoreplay: .string "Press (r) to fully restart the game and play again. \nPress (e) if you're done playing. \n"
promptreplay: .string "Enter the number of the user whose game replay you would like to view. \n"


.align 4
wallchar:       .word '#'
playerchar:     .word '@'
boxchar:        .word 'B'
targetchar:     .word 'X'
newline:        .word '\n'

.align 4
move_w:     .byte 0, 1
move_a:     .byte -1, 0
move_s:     .byte 0, -1
move_d:     .byte 1, 0

.align 4
seed: .space 4

.text
.globl _start

_start:
    
    GAMEINIT:
        
        askforboardsize:

            promptx:
            li t3, 3    # min size

            la a0, promptboardsizex
            li a7, 4
            ecall

            li a7, 5
            ecall
            mv t1, a0
            bge a0, t3, prompty
            
            la a0, outputbadinput
            li a7, 4
            ecall
            j promptx

            prompty:
            la a0, promptboardsizey
            li a7, 4
            ecall

            li a7, 5
            ecall
            mv t2, a0
            bge a0, t3, goodboardsize

            la a0, outputbadinput
            li a7, 4
            ecall
            j prompty


            goodboardsize:
            la t0, gridsize
            sb t1, 0(t0)
            sb t2, 1(t0)


        askforplayercount:
            la a0, promptnumplayers
            li a7, 4
            ecall

            li a7, 5
            ecall
            li t1, 1
            blt a0, t1, askforplayercount
            
            la t0, numplayers
            sb a0, 0(t0)

        jal generateinitlocations


        allocatestackspaceforboard:
            li sp, 80000000
            addi sp, sp, -4             # makes board printable using syscall 4
            sw zero, 0(sp)

            jal calculatealignedboardsize      # returns: a0 = aligned board size
            sub sp, sp, a0
            mv s11, sp          # ALWAYS BOARD POINTER IN STACK, NEVER CHANGE IT


        allocatestackspaceforlocations:
            la t0, numplayers 
            lb t1, 0(t0)
            li t0, 8
            mul t0, t0, t1
            sub sp, sp, t0
            mv s10, sp          # START OF LOCATIONS FOR EACH BOARD IN THE STACK, NEVER CHANGE IT

            allocatespaceforleaderboard:
                li t0, 4
                mul t0, t0, t1
                sub sp, sp, t0
                mv s9, sp           # start of leaderboard positions in stack, NEVER CHANGE IT

            mv a0, t1
            mv a1, s10
            jal setstartinglocations
            j GAMELOOP


    GAMERESTART:
        li t0, 8
        addi t1, s8, -1
        mul t0, t0, t1      
        add a1, s10, t0     # location byte
        
        la t0, player
        lb t1, 0(t0)
        lb t2, 1(t0)
        la t0, box
        lb t3, 0(t0)
        lb t4, 1(t0)
        la t0, target
        lb t5, 0(t0)
        lb t6, 1(t0)

        sb t1, 0(a1)
        sb t2, 1(a1)
        sb t3, 2(a1)
        sb t4, 3(a1)
        sb t5, 4(a1)
        sb t6, 5(a1)


    GAMELOOP:
        la t0, whosturn
        lb s8, 0(t0)        # player going now

        mv a0, s11
        mv a1, s8
        jal updateandprintboard

        la a0, outputcurrentplayer
        li a7, 4
        ecall
        mv a0, s8
        li a7, 1
        ecall
        la a0, promptmove
        li a7, 4
        ecall
        li a7, 12
        ecall
        mv s7, a0
        la a0, newline
        li a7, 4
        ecall

        mv a0, s7       # move direction
        mv a1, s8
        jal playermove

        li t0, -1
        beq a0, t0, skiplogmove     # dont store invalid moves in replay


        logmoveinstack:
        addi sp, sp, -4
        sb s7, 0(sp)

        li t0, 8
        addi t1, s8, -1     # work to increment num moves
        mul t0, t0, t1
        add t1, s10, t0

        lb t0, 6(t1)
        addi t0, t0, 1      # increment num moves
        sb t0, 6(t1)


        skiplogmove:
        beq a0, zero, validmove
        li s0, 1
        beq a0, s0, GAMERESTART


        invalidmove:
            la a0, outputinvalid
            li a7, 4
            ecall
            j GAMELOOP


        validmove:
            
            gamestatuscheck:
                mv a0, s8
                jal isgameover
                bne a0, zero, playerout

            j GAMELOOP

        
        playerout:
            mv a0, s11
            mv a1, s8
            jal updateandprintboard
            
            la a0, outputplayerwin
            li a7, 4
            ecall

            mv a0, s8
            li a7, 1
            ecall

            la a0, outputplayerwin2
            li a7, 4
            ecall

            storescoreinleaderboard:

                li t0, 4
                addi t1, s8, -1
                mul t0, t0, t1      # byte offset for player s8 from s9
                add t2, s9, t0      # leaderboard byte

                sb s8, 0(t2)
                sb zero, 1(t2)

                li t0, 8
                addi t1, s8, -1
                mul t0, t0, t1      # byte offset for player s8 from s10
                add t1, s10, t0      # move byte

                lb t0, 6(t1)
                sb t0, 2(t2)

            attemptincrement:
                addi s8, s8, 1
                la t0, whosturn
                sb s8, 0(t0)
                la t0, numplayers
                lb t1, 0(t0)
                ble s8, t1, GAMELOOP


    GAMEOVER:

        mv a0, s9
        jal bubblesortforleaderboard

        jal printleaderboard

        postgameloop:
        la a0, promptpotentialreplay
        li a7, 4
        ecall

        li a7, 12
        ecall
        mv t0, a0

        la a0, newline
        li a7, 4
        ecall
        
        mv a0, t0
        li t0, 'y'
        beq a0, t0, replaystart
        li t0, 'Y'
        beq a0, t0, replaystart
        li t0, 'n'
        beq a0, t0, noreplay
        li t0, 'N'
        beq a0, t0, noreplay

        la a0, outputbadinput
        li a7, 4
        ecall
        j postgameloop

        
        replaystart:
        la a0, promptreplay
        li a7, 4
        ecall

        li a7, 5
        ecall

        la t1, numplayers
        lb t0, 0(t1)
        ble a0, zero, badinput
        bgt a0, t0, badinput
        j replayhandle

        badinput:
        la a0, outputbadinput
        li a7, 4
        ecall
        j replaystart

        replayhandle:

        li t0, 0        #counter
        addi t1, a0, -1     # target
        mv s1, zero     # total moves to skip in stack
        mv s0, s10
        calculateoffset:
        bge t0, t1, printingreplay
        lb t4, 6(s0)
        add s1, s1, t4

        addi s0, s0, 8
        addi t0, t0, 1
        j calculateoffset


        printingreplay:
        
        resetplayer1locations:
            mv a1, s10    # location byte
            
            la t0, player
            lb t1, 0(t0)
            lb t2, 1(t0)
            la t0, box
            lb t3, 0(t0)
            lb t4, 1(t0)
            la t0, target
            lb t5, 0(t0)
            lb t6, 1(t0)

            sb t1, 0(a1)
            sb t2, 1(a1)
            sb t3, 2(a1)
            sb t4, 3(a1)
            sb t5, 4(a1)
            sb t6, 5(a1)

        mv a0, s11
        li a1, 1
        jal updateandprintboard

        mv s4, s9
        addi s4, s4, -4     # replay move in stack
        li t4, 4
        mul t6, s1, t4
        sub s4, s4, t6

        li s2, 0        # counter
        lb s3, 6(s0)       # target
        replayprintloop:
            
            lw a0, 0(s4)

            li t1, 'r'
            beq a0, t1, userrestarted
            li t1, 'R'
            beq a0, t1, userrestarted
            j norestart

            userrestarted:
                mv a1, s10    # location byte
                
                la t0, player
                lb t1, 0(t0)
                lb t2, 1(t0)
                la t0, box
                lb t3, 0(t0)
                lb t4, 1(t0)
                la t0, target
                lb t5, 0(t0)
                lb t6, 1(t0)

                sb t1, 0(a1)
                sb t2, 1(a1)
                sb t3, 2(a1)
                sb t4, 3(a1)
                sb t5, 4(a1)
                sb t6, 5(a1)


            norestart:
            li a1, 1
            jal playermove

            mv a0, s11
            li a1, 1
            jal updateandprintboard

            addi s4, s4, -4
            addi s2, s2, 1
            bge s2, s3, replaydone
            j replayprintloop

        replaydone:
        j postgameloop

        noreplay:
        
        GAMEEXIT:

        la a0, outputgamefinish
        li a7, 4
        ecall
        
        li a7, 10
        ecall
    
    
# --- HELPER FUNCTIONS ---
# Feel free to use, modify, or add to them however you see fit.
     
# Arguments: an integer MAX in a0
# Return: A number from 1 (inclusive) to MAX (inclusive)
notrand:
    mv t0, a0
    li a7, 30
    ecall             # time syscall (returns milliseconds)
    remu a0, a0, t0   # modulus on bottom bits 
    li a7, 32
    ecall             # sleeping to try to generate a different number
    
    addi a0, a0, 1
    jr ra



# Arguments: an integer MAX in a0
# Return: A number from 1 (inclusive) to MAX (inclusive)
lcg:
    addi sp, sp, -16
    sw s0, 0(sp)    
    sw s1, 4(sp)
    sw s2, 8(sp)
    sw s3, 12(sp)
    
    mv s3, a0
    la s0, seed
    lw s2, 0(s0)
    bne s2, zero, runninglcg


    initlcg:
    li a7, 30
    ecall
    slli a0, a0, 16
    srli s2, a0, 16


    runninglcg:
    li s0, 3007      # a
    li s1, 16381     # m

    mul s2, s2, s0
    rem s2, s2, s1


    la s0, seed
    sw s2, 0(s0)

    rem a0, s2, s3     # random num from 0 -> (max-1)
    addi a0, a0, 1      # now 1 -> max
    
    lw s0, 0(sp)
    lw s1, 4(sp)
    lw s2, 8(sp)
    lw s3, 12(sp)
    addi sp, sp, 16

    ret

# Prints the leaderboard at the end of the game.
printleaderboard:
    la a0, outputleaderboard3
    li a7, 4
    ecall

    li t0, 0
    la t2, numplayers
    lb t1, 0(t2)        # target for leaderboard
    leaderboardprintloop:
        li t2, 4
        mul t2, t2, t0
        add t2, t2, s9

        lb t3, 0(t2)        # which player
        lb t4, 2(t2)        # num moves

        addi t5, t0, 1
        mv a0, t5
        li a7, 1
        ecall

        li a0, ':'
        li a7, 11
        ecall

        li a0, ' '
        li a7, 11
        ecall
        
        la a0, outputcurrentplayer
        li a7, 4
        ecall

        mv a0, t3
        li a7, 1
        ecall

        la a0, outputleaderboard
        li a7, 4
        ecall

        mv a0, t4
        li a7, 1
        ecall

        la a0, outputleaderboard2
        li a7, 4
        ecall

        addi t0, t0, 1
        blt t0, t1, leaderboardprintloop

        
    la a0, outputgamewin
    li a7, 4
    ecall

    lb a0, 0(s9)
    li a7, 1
    ecall

    la a0, outputgamewin2
    li a7, 4
    ecall

    ret




# Arguments: start of array in a0
bubblesortforleaderboard:       
    addi a1, a0, 2

    li t0, 0        # counter outer, i
    la t2, numplayers
    lb t1, 0(t2)       # target outer, size of array,
    li t2, 1
    beq t1, t2, finish
    outerloop:


    li t2, 0    # inner loop counter, j
    sub t3, t1, t0               
    addi t3, t3, -1           # arraysize - i - 1, inner target
    compareloop:
    
    # Load array[j] and array[j + 1]
    li t4, 4
    mul t4, t4, t2      
    add a2, t4, a0
    add t4, t4, a1

    lb t5, 0(t4)
    lb t6, 4(t4)
    
    ble t5, t6, noswap           

    lw t5, 0(a2)
    lw t6, 4(a2)

    sw t6, 0(a2)                 
    sw t5, 4(a2)                  

    noswap:
    addi t2, t2, 1                 # j++
    blt t2, t3, compareloop       

    outerloopincrement:
    addi t0, t0, 1                 # i++
    blt t0, t1, outerloop  

    finish:
    ret



# Generates the initial locations for player, box, target, for all sokoban users.
generateinitlocations:

    addi sp, sp, -8
    sw s0, 0(sp)
    sw ra, 4(sp)
    
    generateboxlocation:
    la a5, box
    la a4, gridsize

    lb a0, 0(a4)
    addi a0, a0, -2     # box has to be interior
    jal lcg      # for x
    addi a0, a0, 1
    sb a0, 0(a5)
    mv t5, a0

    lb a0, 1(a4)
    addi a0, a0, -2     # box has to be interior
    jal lcg      # for y
    addi a0, a0, 1
    sb a0, 1(a5)
    mv t6, a0
    

    generatetargetlocation:
    la a6, target
    la a4, gridsize
    
    lb a0, 0(a4)
    jal lcg      # for x
    sb a0, 0(a6)
    mv t3, a0

    lb a0, 1(a4)
    jal lcg      # for y
    sb a0, 1(a6)
    mv t4, a0
    
    beq t5, t3, and1    # same x 
    j generateboxlocation

    and1:   
    beq t6, t4, generatetargetlocation
    

    generateplayerlocation:
    la s0, player

    la t0, gridsize
    lb a0, 0(t0)
    jal lcg      # for x
    sb a0, 0(s0)
    mv t1, a0

    la t0, gridsize
    lb a0, 1(t0)
    jal lcg      # for y
    sb a0, 1(s0)
    mv t2, a0

    beq t5, t1, and2
    beq t3, t1, and2
    j end

    and2:
    beq t6, t2, generateboxlocation
    beq t4, t2, generateboxlocation

    


    end:
    lw s0, 0(sp)
    lw ra, 4(sp)
    addi sp, sp, 8

    ret



# Argument: Address to start board at, in a0
constructemptygameboardinstack:

    la t0, gridsize
    lb a5, 0(t0)    # a5 = grid width
    lb a6, 1(t0)    # a6 = grid height
    la t0, wallchar
    lb a2, 0(t0)    # a2 = '#', wallchar
    la t0, newline
    lb a3, 0(t0)    # a3 = '\n', new line
    li a4, ' '      # a4 = ' ', empty space


    li t0, 0            # counter
    addi t1, a5, 2      # target includes left and right corners
    
    constructboardceiling:
    sb a2, 0(a0)
    addi t0, t0, 1
    addi a0, a0, 1
    blt t0, t1, constructboardceiling

    sb a3, 0(a0)
    addi a0, a0, 1
	
    
    li t0, 0        # row counter
    mv t1, a6       # row target
    # a2 is still wallchar
    constructboardcenter:

    li t2, 0        # index within row counter
    mv t3, a5       # index within row target

    sb a2, 0(a0)
    addi a0, a0, 1  # make left wall

    constructemptyrow:
    sb a4, 0(a0)
    addi a0, a0, 1
    addi t2, t2, 1
    blt t2, t3, constructemptyrow

    sb a2, 0(a0)
    addi a0, a0, 1  # make right wall

    sb a3, 0(a0)
    addi a0, a0, 1

    addi t0, t0, 1
    blt t0, t1, constructboardcenter


    li t0, 0            # counter
    addi t1, a5, 2      # target includes left and right corners

    constructboardfloor:
    sb a2, 0(a0)
    addi t0, t0, 1
    addi a0, a0, 1
    blt t0, t1, constructboardfloor

    sb a3, 0(a0)
    addi a0, a0, 1


    fillendwithzeros:
    lb t0, 0(a0)
    beq t0, zero, finito

    sb zero, 0(a0)
    addi a0, a0, 1
    j fillendwithzeros

	
    finito:
    ret



# Argument: Address of board in a0, which player's board it is in a1.
updateandprintboard:

    addi sp, sp, -8
    sw s0, 0(sp)
    sw ra, 4(sp)

    jal constructemptygameboardinstack      # empty board at a0

    
    li t0, 8
    addi a1, a1, -1
    mul t0, t0, a1      # byte offset for player a1 from s10

    add s0, s10, t0     # location byte
    
    placetarget:
    lb a0, 4(s0)
    lb a1, 5(s0)
    la t1, targetchar
    lb a2, 0(t1)
    mv a3, s11
    jal placeonstackboard

    placebox:
    lb a0, 2(s0)
    lb a1, 3(s0)
    la t1, boxchar
    lb a2, 0(t1)
    mv a3, s11
    jal placeonstackboard

    placeplayer:
    lb a0, 0(s0)
    lb a1, 1(s0)
    la t1, playerchar
    lb a2, 0(t1)
    mv a3, s11
    jal placeonstackboard

    mv a0, s11
    li a7, 4            # actually print board
    ecall

    lw s0, 0(sp)
    lw ra, 4(sp)
    addi sp, sp, 8

    ret



# Returns: Board size in bytes based on global constant gridsize, in a0, rounded up to the nearest multiple of 4.
calculatealignedboardsize:

    la t0, gridsize
    lb t1, 0(t0)        # board width
    lb t2, 1(t0)        # board height

    addi t1, t1, 3      # account for left and right walls, plus the newLine char
    addi t2, t2, 2      # account for board ceiling and floor

    mul a0, t1, t2      # a0 = board size in bytes

    li t0, 4
    rem a1, a0, t0
    sub a1, t0, a1
    add a0, a0, a1
    
    ret



# Arguments: x in a0, y in a1, character to place in a2, address of board in a3.
placeonstackboard:
    la t0, gridsize
    lb t1, 0(t0)        # board width
    lb t2, 1(t0)        # board height
    
    addi t1, t1, 3      # account for left and right walls + newline
    addi t2, t2, 1      # account for board ceiling
    
    sub t2, t2, a1

    mul t0, t1, t2

    add a3, a3, t0      # start of correct row
    add a3, a3, a0      # correct index

    sb a2, 0(a3)

    ret



# Arguments: Direction in a0 (wasd), Which player is moving in a1.
# Returns: -1 in a0 if move didn't happen, 0 in a0 if it did, 1 if the player restarts the game.
playermove:

    addi sp, sp, -16
    sw s0, 0(sp)
    sw s1, 4(sp)
    sw s2, 8(sp)
    sw s3, 12(sp)

    la t0, gridsize
    li s0, 1            # lower bound for x, y
    lb s1, 0(t0)        # upper bound for x
    lb s2, 1(t0)        # upper bound for y

    li t0, 8
    addi a1, a1, -1
    mul t0, t0, a1      # byte offset for player a1 from s10
    add s3, s10, t0     # address of locations for player 


    li t0, 'w'
    beq a0, t0, w
    li t0, 'W'
    beq a0, t0, w

    li t0, 'a'
    beq a0, t0, a
    li t0, 'A'
    beq a0, t0, a

    li t0, 's'
    beq a0, t0, s
    li t0, 'S'
    beq a0, t0, s

    li t0, 'd'
    beq a0, t0, d
    li t0, 'D'
    beq a0, t0, d

    li t0, 'r'
    beq a0, t0, restart
    li t0, 'R'
    beq a0, t0, restart

    j invalid       # non valid input, no move

    w:
    la t0, move_w
    lb t1, 0(t0)
    lb t2, 1(t0)
    j checkforwall

    a:
    la t0, move_a
    lb t1, 0(t0)
    lb t2, 1(t0)
    j checkforwall

    s:
    la t0, move_s
    lb t1, 0(t0)
    lb t2, 1(t0)
    j checkforwall

    d:
    la t0, move_d
    lb t1, 0(t0)
    lb t2, 1(t0)

    checkforwall:
    lb t3, 0(s3)
    lb t4, 1(s3)

    add t3, t3, t1      # 1 over from player
    add t4, t4, t2

    blt t3, s0, invalid
    blt t4, s0, invalid
    bgt t3, s1, invalid
    bgt t4, s2, invalid

    checkforbox:
    lb t5, 2(s3)
    lb t6, 3(s3)

    beq t3, t5, boxand
    j empty
    boxand:
    beq t4, t6, nexttobox

    empty:
    sb t3, 0(s3)
    sb t4, 1(s3)
    j valid
    
    nexttobox:
    addi sp, sp, -8
    sw s4, 0(sp)        
    sw s5, 4(sp)

    add s4, t3, t1      # 2 away from player
    add s5, t4, t2

    boxnexttowall:
    blt s4, s0, invalidwithbox
    blt s5, s0, invalidwithbox
    bgt s4, s1, invalidwithbox
    bgt s5, s2, invalidwithbox


    boxnexttovalidspace:
    sb s4, 2(s3)    # box
    sb s5, 3(s3)
    sb t3, 0(s3)    # player
    sb t4, 1(s3)

    lw s4, 0(sp)        
    lw s5, 4(sp)
    addi sp, sp, 8

    j valid
    

    valid:
    li a0, 0        # valid, ret 0
    j fin

    invalid:
    li a0, -1       # not valid move, ret -1
    j fin

    invalidwithbox:
    li a0, -1
    lw s4, 0(sp)        
    lw s5, 4(sp)
    addi sp, sp, 8
    j fin

    restart:
    li a0, 1

    fin:
    lw s0, 0(sp)
    lw s1, 4(sp)
    lw s2, 8(sp)
    lw s3, 12(sp)
    addi sp, sp, 16

    ret



# Argument: Which game in a0.
# Returns: -1 if the game is over, 0 otherwise, in a0.
isgameover:
    
    li t0, 8
    addi a0, a0, -1
    mul t0, t0, a0      # byte offset for player a0 from s10
    add t5, s10, t0     # location byte

    lb t1, 2(t5)
    lb t2, 3(t5)
    lb t3, 4(t5)
    lb t4, 5(t5)

    beq t1, t3, checky
    j notover

    checky:
    beq t2, t4, over
    j notover
    
    notover:
    mv a0, zero
    ret

    over:
    li a0, -1
    ret



# Argument: Number of sokoban players in a0, address in a1.
setstartinglocations:

    la t0, player
    lb t1, 0(t0)
    lb t2, 1(t0)
    la t0, box
    lb t3, 0(t0)
    lb t4, 1(t0)
    la t0, target
    lb t5, 0(t0)
    lb t6, 1(t0)

    li t0, 0        # counter
    playerloop:
    sb t1, 0(a1)
    sb t2, 1(a1)
    sb t3, 2(a1)
    sb t4, 3(a1)
    sb t5, 4(a1)
    sb t6, 5(a1)
    sb zero, 6(a1)
    sb zero, 7(a1)

    addi t0, t0, 1
    addi a1, a1, 8
    blt t0, a0, playerloop

    ret


