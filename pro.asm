.MODEL SMALL
.STACK 100H 
.DATA
  MENU DB '=== SECURE OPTION ==='
       DB 10,13,'1- Send'
       DB 10,13,'2- Receive'
       DB 10,13,'3- EXIT'
       DB 10,13,'Choose an option: $'
     
  message DB 'Message : $'
  msg_key   DB 'Entre key : $'
  msg_rkey DB  'Enter key to unlock: $'
  msg_none  DB 'No message in memory!$'
  msg_ok    DB 'Sent (encrypted): $'
  msg_decrypted DB 'Correct! Message: $'
  wrong_key     DB  'Wrong key! ',10,13,'$'
  msg_destroyed DB 'MESSAGE DESTROYED!$'
  msg_pending DB 'Previous message not received yet!$';;;;;;;;;;;;;;;;;;;;;;;
  m_back         DB 10,13,'Press any key...$'
  nl            DB 10,13,'$'
  
  buf  DB 30,?,30 dup(0)  ;box for reciving message
  fax  DB 30 dup(0)    ;buffer for message that encrypted
  dec_buf DB 30 dup(0) ;buffer for message that decrypted
  k_value DB 0         ;buffer for key 
  sent DB 0            ;flag for buffer message,if there message 1 
  count DB 0            ;Attempt counter (Max 3 tries)
  recieve_key DB 0     
  
  print MACRO msg
  MOV DX,OFFSET msg 
    MOV AH,9 
    INT 21H 
  ENDM
 ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
.CODE
    main PROC FAR 
    MOV AX,@data
      MOV DS,AX
 
      menu_loop:     ;show list
         MOV Ax,3  ;open new screen
         INT 10H
         print MENU
         
       MOV AH,1  ;read number
       INT 21H 
         
       MOV BH,AL
       MOV AX,3
       INT 10H
         
       CMP BH,'1'
       JE option1
         
       CMP BH,'2'
       JE option2
         
       CMP BH,'3'
       JE option3
         
       JMP menu_loop
       
   option1:
       call do_send
       JMP back
       
   option2:
       call do_receive   ;????? ???? ?? ????? ??? ??? ??????? ???? ?????? 
       JMP back
       
   option3:
       MOV AH,4CH  ;=.EXIT
       INT 21H
       
   back:
       print m_back           
    mov ah,1
    int 21h
    jmp menu_loop
main ENDP

;--------------------------------------------
read_key PROC 
     MOV AH,1
     INT 21H 
     SUB AL,'0'     ;'0'=48
     MOV k_value,AL
     print nl
     RET
 
 read_key ENDP
;--------------------------------------------

read_rkey PROC
    MOV AH,1
    INT 21H
    SUB AL,'0'
    MOV recieve_key,Al    
    print nl
    RET
    
read_rkey ENDP

; ==========================================
;            OPTION 1:SENDER
;===========================================
do_send PROC
   CMP sent,0 ;check if channel is free
   JE DO
   print msg_pending ;prevent overwritting unread msg
   JMP S_END
   
  DO: 
   print message
   MOV DX,OFFSET buf
   MOV AH,10  ;read string
   INT 21H
   print nl 
    
    
   MOV CL,buf+1 ;len
   MOV CH,0 
   CMP CX,0
   JE S_END  ;USER NOT ENTRE MESSAGE len=0 
    
   print msg_key
   call read_key
   
   MOV SI,OFFSET buf+2
   MOV DI,OFFSET fax

   encrypt_loop:
       MOV AL,[SI]
       XOR AL,k_value
       MOV [DI],AL
       INC SI
       INC DI 
       LOOP encrypt_loop
       
       MOV sent,1   ;;;;
       print msg_ok
  
       MOV CL,buf+1  ;before cx=0,now cx is the len 
       MOV CH,0
       MOV SI,OFFSET fax
  
  print_encrypt:
      MOV DL,[SI]
      MOV AH,2
      INT 21H 
      INC SI 
      LOOP print_encrypt
      
  S_END:
    ret
  do_send endp
 
 
  
; ==========================================
;            OPTION 2:RECEIVER
;===========================================

do_receive PROC 
    mov count,3
    CMP sent,0              ;check if msg send
    JNE R_KEY
    print msg_none
    JMP R_END
    
    R_KEY:
     
        dec count
        print msg_rkey
        call read_rkey
        
        MOV AL,recieve_key
        CMP AL,K_value     ;Verify key
        JE decrypt
        
        print wrong_key
        CMP count,0        ;Check if all attempts are exhausted
        JNE R_KEY 
        
        CALL set_red_screen
        MOV sent,0         ; empty channel
        
        print msg_destroyed         
        JMP R_END
        
   decrypt:
        CALL set_green_screen ;valid key
        MOV CH,0
        MOV CL,buf+1 
       
        LEA SI,fax
        LEA DI,dec_buf
        
   decrypt_loop:
        MOV DL,[SI]
        XOR DL,recieve_key
        MOV [DI],DL
        INC SI
        INC DI
        LOOP decrypt_loop
        
        print msg_decrypted
        
        MOV CL,buf+1
        MOV CH,0
        LEA SI,dec_buf
        

   print_decrypt:
        MOV DL,[SI]
        MOV AH,2
        INT 21H
        INC SI
        LOOP print_decrypt
        
        print nl
        MOV sent,0            ;Reset flag after successful delivery
        
 
  R_END:
    ret
  do_receive ENDP
  
  
; -----------------------------------------------

set_red_screen proc
    MOV AH,6H
    MOV BH,4FH       ;4=RED Background,F=Bright White Text
    MOV CX,0000H     ;Top-left(0,0)
    MOV DX,184FH     ;Bottom-right(24,79)
    INT 10H
    
    MOV AH,2H
    MOV BH,00H
    MOV DX,0000H
    INT 10H
    RET
    set_red_screen ENDP
    
    
set_green_screen PROC
    ; Move cursor to top-left (0,0)
    MOV AH, 02H
    MOV BH, 00H
    MOV DX, 0000H
    INT 10H

    ; Fill entire screen (2000 cells = 80x25) with spaces & Green background
    MOV AH, 09H
    MOV AL, ' '             ; Space character
    MOV BH, 00H             ; Page 0
    MOV BL, 2FH             ; 2 = Green Background, F = Bright White Text
    MOV CX, 2000            ; 80 columns * 25 rows = 2000 characters
    INT 10H
    RET
set_green_screen ENDP
END main
 
 
 