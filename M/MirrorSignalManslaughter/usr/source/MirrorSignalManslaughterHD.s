;*---------------------------------------------------------------------------
;  :Program.	MirrorSignalManslaughterHD.asm
;  :Contents.	Slave for "MirrorSignalManslaughter"
;  :Author.	JOTD
;  :Original	v1 JOTD
;  :History.	23.05.01 started
;		11.02.05 rework
;  :Requires.	-
;  :Copyright.	Public Domain
;  :Language.	68000 Assembler
;  :Translator.	Devpac 3.14, Barfly 2.9
;  :To Do.
;---------------------------------------------------------------------------*

	INCDIR	Include:
	INCLUDE	whdload.i
	INCLUDE	whdmacros.i

	IFD BARFLY
	OUTPUT	"MirrorSignalManslaughter.slave"
	BOPT	O+				;enable optimizing
	BOPT	OG+				;enable optimizing
	BOPT	ODd-				;disable mul optimizing
	BOPT	ODe-				;disable mul optimizing
	BOPT	w4-				;disable 64k warnings
	BOPT	wo-			;disable optimizer warnings
	SUPER
	ENDC

APPLY_PATCHLIST:MACRO
	movem.l	A0-A2/D0-D1,-(A7)
	sub.l	A1,A1
	lea	pl_\1(pc),A0
	move.l	_resload(pc),a2
	jsr	(resload_Patch,a2)
	movem.l	(A7)+,A0-A2/D0-D1
	ENDM

;CHIP_ONLY
;============================================================================

	IFD	CHIP_ONLY
CHIPMEMSIZE	= $200000
FASTMEMSIZE	= $0000
	ELSE
CHIPMEMSIZE	= $80000
FASTMEMSIZE	= $80000
	ENDC

NUMDRIVES	= 1
WPDRIVES	= %0000

;HRTMON
DISKSONBOOT
BOOTBLOCK
;HDINIT
;MEMFREE	= $100
;NEEDFPU
;SETPATCH
;STACKSIZE = 5000



;============================================================================


slv_Version	= 17
slv_Flags	= WHDLF_NoError|WHDLF_EmulPriv
slv_keyexit	= $5D	; num '*'

	INCLUDE	whdload/kick13.s

;============================================================================

	IFD BARFLY
	DOSCMD	"WDate  >T:date"
	ENDC


DECL_VERSION:MACRO
	dc.b	"1.0"
	IFD BARFLY
		dc.b	" "
		INCBIN	"T:date"
	ENDC
	IFD	DATETIME
		dc.b	" "
		incbin	datetime
	ENDC
	ENDM


slv_name	dc.b	"Mirror Signal Manslaughter"
		IFD	CHIP_ONLY
		dc.b	" (CHIP ONLY)"
		ENDC
		dc.b	0
slv_copy		dc.b	"2026 LukHash",0
slv_info		dc.b	"Install by JOTD",10,10
		dc.b	"Version "
		DECL_VERSION
		dc.b	0
slv_CurrentDir
	dc.b	0

;---
slv_config

	dc.b	0

	dc.b	"$","VER: slave "
	DECL_VERSION
		dc.b	$A,$D,0

		even

;============================================================================

	;initialize kickstart and environment


_bootblock:
	movem.l	a0-a2/a6/d0-d1,-(A7)

	;get tags
	lea	(_tag,pc),a0
	move.l	_resload(pc),a2
	jsr	(resload_Control,a2)

	; sets cache in chip memory to speedup the game

	move.l	#WCPUF_Base_WT|WCPUF_Exp_CB|WCPUF_Slave_CB|WCPUF_IC|WCPUF_DC|WCPUF_BC|WCPUF_SS|WCPUF_SB,d0
	move.l	#WCPUF_All,d1
	jsr	(resload_SetCPU,a2)

	lea	pl_bootblock(pc),a0
	move.l	a4,a1
	move.l	_resload(pc),a2
	jsr	resload_Patch(a2)
	
;	move.l	#$10000-$5BE8,d0
;	move.l	#MEMF_CHIP,d1 
;	move.l	4,A6
;	jsr		_LVOAllocMem(a6)
;	movem.l	(a7)+,a0-a2/a6/d0-d1

	jsr	($C,a4)		; calls bootblock

	; never reached
	moveq.l	#0,D0
	rts

_quit		pea	TDREASON_OK
		move.l	(_resload,pc),a2
		jmp	(resload_Abort,a2)
		
go:
	movem.l	d0-a6,-(a7)
	move.l	_resload(pc),a2
	move.l	a5,a1
	lea	pl_boot(pc),a0
	jsr		resload_Patch(a2)
	movem.l	(a7)+,d0-a6
	JMP	(a5)
	

check_quitkey:
	move.b	$bfec01,d0
	NOT.B	D0			;47f70b34: 4600
	ROR.B	#1,D0			;47f70b36: e218
	cmp.b	_keyexit(pc),d0
	beq		_quit

	rts


jump_a2:
	MOVE.W	(48,A4),D3		;00728: 362c0030
	JMP	(A2)			;0072c: 4ed2

;---------------

pl_bootblock:
	PL_START
	PL_P	$52,go
	PL_END


pl_boot:
	PL_START
	PL_NOP	$0037a,4		; remove zero vbr
	PL_R	$00580			; remove cache flush routine
	PL_P	$00328,jump_a2
	PL_END
	
pl_main:
	PL_START
	PL_L	$3672-$a00,$70004E71	; read VBR => A0=0
	PL_B	$3680-$a00,$60		; skip PCR/CACR shit
	PL_R	$3a78-$a00	; skip VBR,PCR/CACR shit
	PL_W	$3576-$a00,$7000
	PL_NOP	$3578-$a00,4
	PL_END

	
_tag		dc.l	WHDLTAG_CUSTOM1_GET
_custom1	dc.l	0
		dc.l	WHDLTAG_CUSTOM2_GET
_custom2	dc.l	0
		dc.l	0
boot_base:
	dc.l	0

