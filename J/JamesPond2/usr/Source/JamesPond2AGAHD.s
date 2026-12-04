;*---------------------------------------------------------------------------
;  :Program.	RobocodHD.asm
;  :Contents.	Slave for "Robocod"
;  :Author.	JOTD, from Wepl sources
;  :Original	v1 
;  :Version.	$Id: RobocodHD.asm 1.2 2002/02/08 01:18:39 wepl Exp wepl $
;  :History.	%DATE% started
;  :Requires.	-
;  :Copyright.	Public Domain
;  :Language.	68000 Assembler
;  :Translator.	Devpac 3.14, Barfly 2.9
;  :To Do.
;---------------------------------------------------------------------------*

	INCDIR	Include:
	INCLUDE	whdload.i
	INCLUDE	whdmacros.i
	INCLUDE	lvo/dos.i

	IFD BARFLY
	OUTPUT	"JamesPond2Aga.slave"
	BOPT	O+				;enable optimizing
	BOPT	OG+				;enable optimizing
	BOPT	ODd-				;disable mul optimizing
	BOPT	ODe-				;disable mul optimizing
	BOPT	w4-				;disable 64k warnings
	BOPT	wo-			;disable optimizer warnings
	SUPER
	ENDC

;============================================================================

CHIPMEMSIZE	= $1FF000

FASTMEMSIZE	= $100000
NUMDRIVES	= 1
WPDRIVES	= %0000

;DISKSONBOOT
;DOSASSIGN
BOOTDOS
;DEBUG
INITAGA
HDINIT
;HRTMON
;CACHE
IOCACHE		= 10000
;MEMFREE	= $200
;NEEDFPU
SETPATCH
BLACKSCREEN
FORCEPAL


;============================================================================

slv_Version	= 17
slv_Flags	= WHDLF_NoError|WHDLF_Examine
slv_keyexit	= $5D	; num '*'

	INCLUDE	kick31cd32.s

;============================================================================

slv_name		dc.b	"James Pond 2 - Robocod AGA",0
slv_copy		dc.b	"1992 Millenium",0
JP2_LegacyInfo:
	dcb.b	61,0	; reserved: preserve original code offsets
slv_CurrentDir:
	dc.b	"data",0
JP2_LegacyConfig:
		dc.b	0	; reserved: preserve original code offsets

_main:
	dc.b	"robocod",0
_args		dc.b	10
_args_end
	dc.b	0
	EVEN


_bootdos
	move.l	(_resload,pc),a2		;A2 = resload


	;open doslib
		lea	(_dosname,pc),a1
		move.l	(4),a6
		jsr	(_LVOOldOpenLibrary,a6)
		move.l	d0,a6			;A6 = dosbase

	bsr	_patch_cd32_libs
	
	;load & execute main
		lea	_main(pc),a0
		lea	_args(pc),a1
		lea	_patch_exe(pc),a5
		moveq	#_args_end-_args,d0
		bsr	_load_exe

_quit		pea	TDREASON_OK
		move.l	(_resload,pc),a2
		jmp	(resload_Abort,a2)

; < d7: seglist

_patch_exe:
		move.l	d7,a1
		addq.l	#4,a1
		
		lea	pl_main(pc),a0
		move.l	_resload(pc),a2
		bra.w	JP2_Install
		rts			; retained original return (tail branch above)


pl_main
	PL_START
	PL_W	$18318,$603E          ; remove protection
	PL_NOP	$18318+$44,2			; ??
	
	PL_W	$1E556-$61D0,$7201	; D1 <- 1
	PL_S	$1E558-$61D0,$D6-$58	; "press return"
	PL_END
		
; < a0: program name
; < a1: arguments
; < d0: argument string length
; < a5: patch routine (0 if no patch routine)

_load_exe:
	movem.l	d0-a6,-(a7)
	move.l	d0,d2
	move.l	a0,a3
	move.l	a1,a4
	move.l	a0,d1
	jsr	(_LVOLoadSeg,a6)
	move.l	d0,d7			;D7 = segment
	beq	.end			;file not found
	;patch here
	movem.l	d7,-(a7)
	add.l	d7,d7
	add.l	d7,d7
	move.l	d7,a1
	cmp.l	#0,a5
	beq.b	.skip
	movem.l	d0-d6/a1-a6,-(a7)
	jsr	(a5)
	movem.l	(a7)+,d0-d6/a1-a6
.skip
	movem.l	(a7)+,d7
	;call

	move.l	a4,a0
	move.l	($44,a7),d0		;stacksize
	sub.l	#5*4,d0			;required for MANX stack check
	movem.l	d0/d7/a2/a6,-(a7)
	move.l	d2,d0			; argument string length
	jsr	(4,a1)
	movem.l	(a7)+,d1/d7/a2/a6

	;remove exe
	move.l	d7,d1
	jsr	(_LVOUnLoadSeg,a6)

	movem.l	(a7)+,d0-a6
	rts

.end
	jsr	(_LVOIoErr,a6)
	move.l	a3,-(a7)
	move.l	d0,-(a7)
	pea	TDREASON_DOSREAD
	move.l	(_resload,pc),-(a7)
	add.l	#resload_Abort,(a7)
	rts


;===========================================================================
; v2.1 (02-Dec-2026) by Vanfanel: optional second-button jump (CUSTOM2=1).
; Tail-called from _patch_exe instead of its original resload_Patch call.
; All original game patches are always applied first. The game executable
; is unchanged on disk. UP polling and non-jump uses of UP are untouched.
;===========================================================================
JP2_Install:
	move.l	a1,-(sp)
	move.l	a2,-(sp)
	jsr	resload_Patch(a2)
	movea.l	(sp)+,a2
	movea.l	(sp)+,a1

	movem.l	d0-d7/a0-a6,-(sp)
	lea	JP2_Custom2Tags(pc),a0
	jsr	resload_Control(a2)
	move.l	JP2_Custom2Value(pc),d0
	cmpi.l	#1,d0
	movem.l	(sp)+,d0-d7/a0-a6
	bne.w	JP2_Disabled

	; Validate both original instructions and relocated UP-state pointers.
	movem.l	d0/a0-a3,-(sp)
	movea.l	a1,a0
	adda.l	#$D59E,a0
	cmpi.w	#$4A39,(a0)
	bne.w	JP2_Unsupported
	movea.l	a1,a3
	adda.l	#$D6E8,a3
	cmpi.w	#$13F9,(a3)
	bne.w	JP2_Unsupported
	move.l	2(a0),d0
	cmp.l	2(a3),d0
	bne.w	JP2_Unsupported
	addq.l	#8,d0
	cmp.l	6(a3),d0
	bne.w	JP2_Unsupported

	lea	JP2_LatchPtr(pc),a2
	move.l	d0,(a2)
	lea	JP2_TestJump(pc),a2
	move.w	#$4EB9,(a0)+	; JSR absolute long, replaces TST.B UP
	move.l	a2,(a0)
	lea	JP2_StoreJump(pc),a2
	move.w	#$4EB9,(a3)+	; JSR absolute long, replaces MOVE.B UP,old_UP
	move.l	a2,(a3)+
	move.l	#$4E714E71,(a3)	; fill remaining four bytes with NOPs
	movem.l	(sp)+,d0/a0-a3
	jsr	resload_FlushCache(a2)
	rts
JP2_Unsupported:
	movem.l	(sp)+,d0/a0-a3
	rts

; POTGOR bit 14 is active low. MOVE.B sets CCR as the original TST.B did.
JP2_TestJump:
	movem.l	d0/a0,-(sp)
	move.w	#$FF00,$DFF034.l
	move.w	$DFF016.l,d0
	btst	#14,d0
	seq	d0
	lea	JP2_Button2State(pc),a0
	move.b	d0,(a0)
	movem.l	(sp)+,d0/a0
	rts

; Store previous second-button state instead of previous UP state.
JP2_StoreJump:
	move.l	a0,-(sp)
	movea.l	JP2_LatchPtr(pc),a0
	move.b	JP2_Button2State(pc),(a0)
	movea.l	(sp)+,a0
	rts

JP2_LatchPtr:
	dc.l	0
JP2_Button2State:
	dc.w	0
JP2_Disabled:
	rts
JP2_Custom2Tags:
	dc.l	WHDLTAG_CUSTOM2_GET
JP2_Custom2Value:
	dc.l	0
	dc.l	0			; TAG_DONE
	dc.w	$4E71		; original extension padding (NOP)

slv_info:
	dc.b	"adapted by CFou! & JOTD",10
	dc.b	"Updated by Vanfanel",10,10
	dc.b	"Version 2.1 (02-dec-2026)",0
slv_config:
	dc.b	"C2:B:Enable 2-Button Jump",0
	cnop	0,4
