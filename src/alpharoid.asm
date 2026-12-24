; ==========================================================================
; Alpha Roid - ROM de 32 KB
; ==========================================================================
; Generado por tools/mkasm.py a partir del trazado de flujo real.
; Los comentarios provienen de tools/../src/*.notes y estan anclados a
; direccion, de modo que sobreviven a un retrazado.
; ==========================================================================

	org 0x04000


; ----------------------------------------------------------------------
; DATOS cabecera: "AB", INIT en 0x4010 y, en 0x400F, una "Z": la marca con la
;   que el arranque reconoce su propia ranura
;   0x4000..0x4010  (16 bytes)
DATA_cabecera:
	defb 041h,042h	; 4000
	defw 04010h	; 4002  -> arranque
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 4004  ...........
	defb 05ah	; 400f

; ======================================================================
; CODIGO 0x4010..0x4197  (391 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== ARRANQUE =====
; Alpha Roid, de Pony Canyon (1986). La portada lo firman SATORU MIKI y HIROYUKI FUJIWARA. Vuelo de lado, con bases donde se baja a pelear cuerpo a cuerpo con otros robots.
; El programa sale de un compilador: parametros en A, E, C y HL, rutinas de biblioteca al final (0xBEB6), muchos saltos a la instruccion siguiente y variables con sitio fijo en 0xE000-0xEB1E.
; ----------------------------------------------------------------------
arranque:		; INIT: la BIOS salta aqui
	di			;4010
	ld sp,0f370h		;4011   ; la pila, debajo de las variables de la BIOS
	jp prepara_y_empieza		;4014   ; un salto a la instruccion siguiente
prepara_y_empieza:
	call busca_cartucho		;4017   ; la segunda mitad del cartucho, a la vista
	jp juego		;401a   ; y al juego, que no vuelve
busca_cartucho:		; Busca la ranura del cartucho, la pone tambien de 0x8000 a 0xBFFF y engancha la interrupcion
	ld a,000h		;401d   ; desde la ranura 0
mira_ranura:
	ld e,a			;401f
	ld hl,0fcc1h		;4020   ; EXPTBL: que ranuras estan ampliadas
	ld c,a			;4023
	ld b,000h		;4024
	add hl,bc			;4026
	ld a,(hl)			;4027   ; bit 7: esta lo esta
	cp 080h		;4028
	ld a,e			;402a
	jr nz,ranura_sin_ampliar		;402b   ; si no, una sola lectura
	set 7,a		;402d   ; la marca de ranura ampliada, que piden RDSLT y ENASLT
mira_subranura:
	push af			;402f   ; guarda la ranura que se prueba
	ld hl,0400fh		;4030   ; el byte 0x400F de esa ranura
	call 0000ch		;4033   ; BIOS RDSLT - Reads the value of an address in another slot
	cp 05ah		;4036   ; "Z": la marca en 0x400F; la llevan tambien otros cartuchos de la casa
	jr z,cartucho_encontrado		;4038   ; encontrado
	pop af			;403a
	add a,004h		;403b   ; la subranura siguiente
	bit 4,a		;403d   ; hasta cuatro
	jr z,mira_subranura		;403f
	res 7,a		;4041   ; fuera la marca
	res 4,a		;4043   ; y la cuenta de subranuras
	jr ranura_siguiente		;4045
ranura_sin_ampliar:
	push af			;4047
	ld hl,0400fh		;4048   ; el mismo byte 0x400F
	call 0000ch		;404b   ; BIOS RDSLT - Reads the value of an address in another slot
	cp 05ah		;404e   ; la misma marca
	jr z,cartucho_encontrado		;4050
	pop af			;4052
ranura_siguiente:
	inc a			;4053
	bit 2,a		;4054   ; cuatro ranuras y se acabo
	jr z,mira_ranura		;4056
	ei			;4058   ; no ha aparecido: vuelve sin poner la segunda mitad ni enganchar la interrupcion, y el juego sigue igual
	ret			;4059
cartucho_encontrado:
	pop af			;405a
	push af			;405b
	ld hl,08000h		;405c   ; la pagina 2, de 0x8000 a 0xBFFF
	call 00024h		;405f   ; BIOS ENASLT - Switches to specified slot and page definitively | a la misma ranura del cartucho
	ld hl,0fd9fh		;4062   ; H.TIMI: el gancho de la interrupcion
	ld a,0f7h		;4065   ; el codigo de RST 30h: llamar a otra ranura
	di			;4067   ; sin que entre una interrupcion a medias
	ld (hl),a			;4068
	pop af			;4069
	inc hl			;406a   ; detras del RST 30h va la ranura
	ld (hl),a			;406b
	ld de,interrupcion		;406c   ; y la direccion: 0x4185
	inc hl			;406f   ; detras, la direccion
	ld (hl),e			;4070
	inc hl			;4071
	ld (hl),d			;4072
	inc hl			;4073
	ld a,0c9h		;4074   ; y un RET
	ld (hl),a			;4076
	ei			;4077
	ret			;4078

; ----------------------------------------------------------------------
; ===== BIBLIOTECA: PANTALLA, MANDO Y SONIDO =====
; ----------------------------------------------------------------------
espera_vdp:		; Unos ciclos para que el VDP coja la direccion
	ex (sp),hl			;4079   ; dos cambios que se anulan: solo gastan tiempo
	ex (sp),hl			;407a
	ret			;407b
pon_registro:		; El registro A del VDP, con el valor E
	di			;407c   ; que no se cruce la interrupcion
	ld b,a			;407d   ; WRTVDP quiere el valor en B y el registro en C
	ld c,e			;407e
	call 00047h		;407f   ; BIOS WRTVDP - Writes data in the VDP-register
	ei			;4082
	ret			;4083
pon_colores:		; Letra A, fondo E y borde C
	ld hl,0f3e9h		;4084   ; FORCLR, el color de la letra
	ld (hl),a			;4087
	ld a,e			;4088
	ld hl,0f3eah		;4089   ; BAKCLR, el del fondo
	ld (hl),a			;408c
	ld a,c			;408d
	ld hl,0f3ebh		;408e   ; BDRCLR, el del borde
	ld (hl),a			;4091
	ld a,002h		;4092   ; y los aplica, en SCREEN 2
	call 00062h		;4094   ; BIOS CHGCLR - Changes the screen colors
	call pon_screen2		;4097   ; SCREEN 2 en limpio
	ret			;409a
pon_screen2:		; SCREEN 2 en limpio
	ld hl,00000h		;409b   ; toda la VRAM
	ld de,04000h		;409e   ; 16 KB
	ld c,000h		;40a1   ; a cero
	call rellena_vram		;40a3   ; DE bytes de valor C desde HL
	call 0003bh		;40a6   ; BIOS INITIO - Initialises the device
	ld hl,0fcafh		;40a9   ; SCRMOD, el modo de pantalla
	ld a,002h		;40ac   ; pantalla 2
	ld (hl),a			;40ae
	call 00069h		;40af   ; BIOS CLRSPR - Initialises all sprites
	ld a,002h		;40b2   ; SCREEN 2
	call 0005fh		;40b4   ; BIOS CHGMOD - Switches to given screen mode
	call 00072h		;40b7   ; BIOS INIGRP - Switches to SCREEN 2 (high resolution screen with 256*192 pixels) | y otra vez: tres rutinas de la BIOS para lo mismo
	call 0007eh		;40ba   ; BIOS SETGRP - Switches VDP to SCREEN 2 mode
	call 000c3h		;40bd   ; BIOS CLS - Clears the screen
	ret			;40c0
lee_vram:		; El byte HL de la VRAM, en A
	di			;40c1
	ld a,l			;40c2   ; la direccion, byte bajo primero
	out (099h),a		;40c3   ; el byte bajo, al VDP
	ld a,h			;40c5   ; y el alto, sin el bit 6: para leer
	out (099h),a		;40c6   ; el alto, y ya sabe donde
	call espera_vdp		;40c8   ; unos ciclos para que el VDP coja la direccion
	in a,(098h)		;40cb   ; el dato
	ei			;40cd
	ret			;40ce
escribe_vram:		; E, en la direccion HL de la VRAM
	di			;40cf
	ld a,l			;40d0   ; byte bajo
	out (099h),a		;40d1   ; el byte bajo, al VDP
	ld a,h			;40d3
	add a,040h		;40d4   ; el bit 6: para escribir
	out (099h),a		;40d6   ; el alto, y ya sabe donde
	call espera_vdp		;40d8   ; unos ciclos para que el VDP coja la direccion
	ld a,e			;40db
	out (098h),a		;40dc   ; el dato
	ei			;40de
	ret			;40df
rellena_vram:		; DE bytes de valor C desde HL
	di			;40e0
	ld a,l			;40e1
	out (099h),a		;40e2   ; el byte bajo, al VDP
	ld a,h			;40e4
	add a,040h		;40e5   ; para escribir
	out (099h),a		;40e7   ; el alto, y ya sabe donde
	call espera_vdp		;40e9   ; unos ciclos para que el VDP coja la direccion
sigue_rellenando:
	ld a,c			;40ec
	out (098h),a		;40ed   ; el VDP avanza solo de casilla
	dec de			;40ef   ; hasta que DE llegue a cero
	ld a,d			;40f0
	or e			;40f1
	jp nz,sigue_rellenando		;40f2
	ei			;40f5
	ret			;40f6
copia_a_vram:		; BC bytes de HL (memoria) a DE (VRAM)
	di			;40f7
	ld a,e			;40f8
	out (099h),a		;40f9   ; el byte bajo, al VDP
	ld a,d			;40fb
	add a,040h		;40fc   ; para escribir
	out (099h),a		;40fe   ; el alto, y ya sabe donde
	call espera_vdp		;4100   ; unos ciclos para que el VDP coja la direccion
sigue_copiando:
	ld a,(hl)			;4103
	out (098h),a		;4104   ; el VDP avanza solo de casilla
	inc hl			;4106
	dec bc			;4107   ; hasta que BC llegue a cero
	ld a,b			;4108
	or c			;4109
	jp nz,sigue_copiando		;410a
	ei			;410d
	ret			;410e
copia_de_vram:		; BC bytes de HL (VRAM) a DE (memoria)
	di			;410f
	ld a,l			;4110   ; sin el bit 6: para leer
	out (099h),a		;4111   ; el byte bajo, al VDP
	ld a,h			;4113
	out (099h),a		;4114   ; el alto, y ya sabe donde
	call espera_vdp		;4116   ; unos ciclos para que el VDP coja la direccion
sigue_leyendo:
	in a,(098h)		;4119   ; el VDP avanza solo de casilla
	ld (de),a			;411b
	inc de			;411c   ; hasta que BC llegue a cero
	dec bc			;411d
	ld a,b			;411e
	or c			;411f
	jp nz,sigue_leyendo		;4120
	ei			;4123
	ret			;4124
lee_direccion:		; Hacia donde se empuja: mando 2, mando 1 o cursores; el primero que marque algo
	ld a,002h		;4125   ; el mando del puerto 2
	call 000d5h		;4127   ; BIOS GTSTCK - Returns the joystick status
	or a			;412a
	ret nz			;412b   ; con uno que marque basta
	ld a,001h		;412c   ; el del puerto 1
	call 000d5h		;412e   ; BIOS GTSTCK - Returns the joystick status
	or a			;4131
	ret nz			;4132   ; lo mismo
	ld a,000h		;4133   ; los cursores
	call 000d5h		;4135   ; BIOS GTSTCK - Returns the joystick status
	ret			;4138
lee_direccion_otra:		; La misma lectura con un bucle; nadie la llama
	ld b,002h		;4139   ; los tres: B baja de 2 a 0
sigue_direccion_otra:
	ld a,b			;413b
	push bc			;413c
	call 000d5h		;413d   ; BIOS GTSTCK - Returns the joystick status
	pop bc			;4140
	or a			;4141
	ret nz			;4142   ; vuelve si marca algo
	dec b			;4143
	ret c			;4144
	jr sigue_direccion_otra		;4145
lee_boton:		; El boton: mando 2, mando 1 o la barra
	ld a,002h		;4147   ; el boton 1 del mando 2
	call 000d8h		;4149   ; BIOS GTTRIG - Returns current trigger status
	or a			;414c
	ret nz			;414d   ; con uno que este apretado basta
	ld a,001h		;414e   ; el boton 1 del mando 1
	call 000d8h		;4150   ; BIOS GTTRIG - Returns current trigger status
	or a			;4153
	ret nz			;4154   ; lo mismo
	ld a,000h		;4155   ; la barra
	call 000d8h		;4157   ; BIOS GTTRIG - Returns current trigger status
	ret			;415a
lee_boton_otra:		; La misma lectura con un bucle; nadie la llama
	ld b,002h		;415b   ; los tres: B baja de 2 a 0
sigue_boton_otra:
	ld a,b			;415d
	push bc			;415e
	call 000d8h		;415f   ; BIOS GTTRIG - Returns current trigger status
	pop bc			;4162
	or a			;4163
	ret nz			;4164   ; vuelve si esta apretado
	dec b			;4165
	ret c			;4166
	jr sigue_boton_otra		;4167
calla_psg:		; El PSG, como al encender
	call 00090h		;4169   ; BIOS GICINI - Initialises PSG and sets initial value for the PLAY statement
	ret			;416c
escribe_psg:		; E, en el registro A del PSG
	call 00093h		;416d   ; BIOS WRTPSG - Writes data to PSG-register
	ret			;4170
lee_psg:		; El registro A del PSG
	call 00096h		;4171   ; BIOS RDPSG - Reads value from PSG-register
	ret			;4174
lee_fila:		; La fila A del teclado
	call 00141h		;4175   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	ret			;4178
ultima_tecla:		; Vacia el almacen del teclado y se queda con la ultima tecla; 0 si no hay
	xor a			;4179
otra_tecla:
	ld e,a			;417a
	call 0009ch		;417b   ; BIOS CHSNS - Tests the status of the keyboard buffer | si queda alguna tecla
	ld a,e			;417e
	ret z			;417f   ; no quedan: devuelve la ultima
	call 0009fh		;4180   ; BIOS CHGET - One character input (waiting) | la saca
	jr otra_tecla		;4183
interrupcion:		; Cincuenta o sesenta veces por segundo, llamada por H.TIMI
	di			;4185
	push af			;4186
	push bc			;4187
	push de			;4188
	push hl			;4189
	call cada_interrupcion		;418a   ; sprites, musica y efectos
	pop hl			;418d
	pop de			;418e
	pop bc			;418f
	pop af			;4190
	ei			;4191
	ret			;4192
abre_interrupciones:		; Un EI suelto; nadie lo llama
	ei			;4193
	ret			;4194
cierra_interrupciones:		; Un DI suelto; nadie lo llama
	di			;4195
	ret			;4196

; ----------------------------------------------------------------------
; DATOS direcciones_de_disparo: Hacia donde salen los disparos, nueve bytes
;   por juego de rayos auxiliares (0, 2, 5 y 7). 2 es al frente y las demas
;   siguen el giro del reloj desde 0, arriba; 255 acaba
;   0x4197..0x41bb  (36 bytes)
DATA_direcciones_de_disparo:
	defb 002h,0ffh,000h,000h,000h,000h,000h,000h,000h	; 4197  .........
	defb 002h,001h,003h,0ffh,000h,000h,000h,000h,000h	; 41a0  .........
	defb 002h,000h,001h,003h,004h,006h,0ffh,000h,000h	; 41a9  .........
	defb 002h,000h,001h,003h,004h,005h,006h,007h,0ffh	; 41b2  .........

; ======================================================================
; CODIGO 0x41bb..0x420c  (81 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== EL JUEGO ENTERO =====
; ----------------------------------------------------------------------
juego:
	ld a,036h		;41bb   ; la segunda tabla de sprites, en 0x1B00
	ld (0e3beh),a		;41bd   ; cual de las dos tablas de sprites se ve: 0x36
	call calla_todo		;41c0   ; el sonido, callado
	call limpia_pantalla		;41c3   ; la pantalla en blanco
	call carga_dibujos_del_vuelo		;41c6   ; los dibujos del vuelo
	ld hl,00000h		;41c9   ; el record, a cero: solo se guarda mientras el ordenador este encendido
	ld (0e3a5h),hl		;41cc   ; guarda el record, en centenas
	ld a,l			;41cf
	ld (0e3a1h),a		;41d0   ; guarda la ronda, desde 0
	ld hl,0ba5ch		;41d3   ; la lista de la ronda 1
	ld (0e2f9h),hl		;41d6   ; desde ahi seguiria quien pidiera continuar
vuelta_a_la_portada:
	call portada		;41d9   ; la portada, hasta que se aprieta el boton
	call partida_nueva		;41dc   ; vidas, puntos y objetos de una partida nueva
	call empieza_ronda		;41df   ; apunta el principio de la ronda
otro_tramo:
	call vuela		;41e2   ; vuela hasta que pase algo: 0 a 3, sigue; 4, sin vidas; 5, partida ganada
	cp 004h		;41e5
	jp c,otro_tramo		;41e7   ; una base visitada o una ronda acabada: sigue el vuelo
	cp 004h		;41ea
	jp nz,mira_el_record		;41ec   ; con 5 no hay "GAME OVER"
	call fin_de_partida		;41ef   ; "GAME OVER!!"
mira_el_record:
	ld hl,(0e3a5h)		;41f2   ; el record contra los puntos
	ex de,hl			;41f5
	ld hl,(0e3a3h)		;41f6   ; los puntos, en centenas
	ld a,e			;41f9
	sub l			;41fa   ; la resta de 16 bits, para comparar
	ld a,d			;41fb
	sbc a,h			;41fc
	jp nc,acaba_partida		;41fd   ; no se ha batido
	ld hl,(0e3a3h)		;4200   ; los puntos, en centenas
	ld (0e3a5h),hl		;4203   ; guarda el record, en centenas
acaba_partida:
	call calla_todo		;4206   ; calla la musica
	jp vuelta_a_la_portada		;4209   ; a la portada

; ----------------------------------------------------------------------
; DATOS txt_ronda_acabada: El aviso de fin de ronda
;   0x420c..0x4228  (28 bytes)
DATA_txt_ronda_acabada:
	defb 047h,04fh,04fh,044h,02ch,059h,04fh,055h,020h,043h,04ch,045h,041h,052h,020h,054h	; 420c  GOOD,YOU CLEAR T
	defb 048h,049h,053h,020h,052h,04fh,055h,04eh,044h,021h,021h,000h	; 421c  HIS ROUND!!.

; ======================================================================
; CODIGO 0x4228..0x426d  (69 bytes)
; ======================================================================


ronda_acabada:		; El aviso, la musica, la ronda siguiente y su premio
	ld bc,002c0h		;4228   ; las 22 filas del decorado
	ld de,01800h		;422b   ; desde arriba del todo
	ld hl,0e3f6h		;422e   ; se repinta el fondo: los disparos desaparecen
	call copia_a_vram		;4231   ; BC bytes de HL (memoria) a DE (VRAM)
	ld a,005h		;4234   ; la musica de ganar
	ld (0eafdh),a		;4236   ; la musica pedida: 5
	ld c,0a1h		;4239   ; amarillo oscuro sobre negro
	push bc			;423b
	ld c,00ah		;423c   ; la fila 10
	ld e,002h		;423e   ; la columna 2
	ld hl,0420ch		;4240   ; "GOOD,YOU CLEAR THIS ROUND!!"
	call escribe_texto		;4243   ; el texto HL en la columna E, fila C, del color de la pila
	pop bc			;4246
espera_musica_de_ronda:
	ld a,(0eafeh)		;4247   ; mientras suene
	or a			;424a
	jp nz,espera_musica_de_ronda		;424b   ; en cuanto calla, sigue
	ld a,(0e3a1h)		;424e   ; la ronda, desde 0
	inc a			;4251   ; la siguiente
	ld (0e3a1h),a		;4252   ; guarda la ronda, desde 0
	ld l,a			;4255   ; el premio: cien veces la ronda acabada (10.000 puntos la primera)
	ld h,000h		;4256
	add hl,hl			;4258   ; por 4
	add hl,hl			;4259
	ld c,l			;425a   ; por 4
	ld b,h			;425b
	add hl,hl			;425c   ; por 8
	add hl,hl			;425d
	add hl,hl			;425e
	ld e,l			;425f   ; por 32
	ld d,h			;4260
	add hl,hl			;4261   ; por 64
	add hl,bc			;4262   ; mas 4 y mas 32: por 100
	add hl,de			;4263
	call suma_puntos		;4264   ; al marcador
	call empieza_ronda		;4267   ; el principio de la ronda nueva
	ld a,003h		;426a   ; 3: a volar otra vez
	ret			;426c

; ----------------------------------------------------------------------
; DATOS txt_game_over
;   0x426d..0x4279  (12 bytes)
DATA_txt_game_over:
	defb 047h,041h,04dh,045h,020h,04fh,056h,045h,052h,021h,021h,000h	; 426d  GAME OVER!!.

; ======================================================================
; CODIGO 0x4279..0x4294  (27 bytes)
; ======================================================================


fin_de_partida:		; "GAME OVER!!" y su musica
	ld a,004h		;4279   ; la musica del final
	ld (0eafdh),a		;427b   ; la musica pedida: 4
	ld c,081h		;427e   ; rojo sobre negro
	push bc			;4280
	ld c,00ah		;4281   ; fila 10, columna 2
	ld e,002h		;4283
	ld hl,0426dh		;4285   ; txt game over
	call escribe_texto		;4288   ; el texto HL en la columna E, fila C, del color de la pila
	pop bc			;428b
espera_musica_de_fin:
	ld a,(0eafeh)		;428c   ; mientras suene
	or a			;428f
	jp nz,espera_musica_de_fin		;4290   ; en cuanto calla, sigue
	ret			;4293

; ----------------------------------------------------------------------
; DATOS mando_a_teclado: La direccion del mando (0 a 8, en el sentido del
;   reloj desde arriba) como en un teclado numerico: 8 arriba, 2 abajo, 4
;   izquierda, 6 derecha; 0, quieto
;   0x4294..0x429d  (9 bytes)
DATA_mando_a_teclado:
	defb 000h,008h,009h,006h,003h,002h,001h,004h,007h	; 4294  .........

; ======================================================================
; CODIGO 0x429d..0x43bd  (288 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== EL VUELO =====
; Una vuelta cada dos interrupciones, o mas si no da tiempo. Devuelve lo que ha pasado: 1, caido en la base; 2, base ganada; 3, ronda acabada; 4, sin vidas; 5, fin.
; Sus primeros 384 bytes hacen ademas de tabla de azar: con ellos se siembran las estrellas (0x653F).
; ----------------------------------------------------------------------
vuela:
	call calla_todo		;429d
	call prepara_vuelo		;42a0   ; la pantalla y las variables del vuelo
	call pinta_marcadores		;42a3   ; el marcador
	ld e,001h		;42a6   ; el registro 1 del VDP
	ld a,0e2h		;42a8   ; 0xE2: pantalla encendida, interrupciones y sprites de 16 x 16
	call pon_registro		;42aa   ; el registro A del VDP, con el valor E
	ld a,002h		;42ad   ; la musica del vuelo
	ld (0eafdh),a		;42af   ; la musica pedida: 2
	xor a			;42b2
	ld (0e2feh),a		;42b3   ; la cuenta de vueltas del vuelo: a cero
vuelta_del_vuelo:
	xor a			;42b6   ; pone a cero la cuenta de interrupciones: el final de la vuelta espera a que llegue a 2
	ld (0e397h),a		;42b7   ; interrupciones desde la ultima vuelta: a cero
	call lee_direccion		;42ba   ; el mando
	ld l,a			;42bd
	ld h,000h		;42be
	ld bc,04294h		;42c0   ; la direccion del mando (0 a 8, en el sentido del reloj desde arriba) como en un teclado numerico: 8 arriba, 2 abajo, 4 izquierda, 6 derecha
	add hl,bc			;42c3
	ld a,(hl)			;42c4   ; como en un teclado numerico
	ld (0e39fh),a		;42c5   ; guarda hacia donde va o mira el jugador
	call lee_boton		;42c8   ; el boton
	ld (0e004h),a		;42cb   ; guarda el boton
	call teclas_escondidas		;42ce   ; la pausa y las teclas escondidas
	cp 08fh		;42d1   ; 0x8F en la fila 6: CODE, F1 y F2 a la vez
	jp nz,juega_vuelta		;42d3   ; no estan
	ld a,(0e3a1h)		;42d6   ; la ronda, desde 0
	cp 007h		;42d9   ; en la ronda 8 no vale
	jp nc,juega_vuelta		;42db   ; sigue jugando
salta_la_ronda:		; Truco: busca el final de la lista y da la ronda por acabada
	ld hl,(0e2f7h)		;42de   ; por donde va la lista de la ronda
	inc hl			;42e1   ; dos bytes por suceso
	inc hl			;42e2
	ld (0e2f7h),hl		;42e3   ; guarda por donde va la lista de la ronda
	dec hl			;42e6
	dec hl			;42e7
	ld a,(hl)			;42e8   ; el primero de los dos...
	inc a			;42e9   ; ...a 255: el final de la ronda
	jp nz,salta_la_ronda		;42ea
	call ronda_acabada		;42ed   ; con aviso, premio y todo
	ret			;42f0
juega_vuelta:
	call mueve_jugador		;42f1   ; el jugador; si entra en una base, la pelea va ahi dentro
	or a			;42f4   ; 0: sigue volando
	ret nz			;42f5   ; se acaba el vuelo, con ese numero
	ld a,(0e3b6h)		;42f6   ; el arma principal: 0 la de serie, 1 H.S. CANNON, 2 WIDE BEAM, 3 BALLISTIC BOMB
	cp 003h		;42f9   ; BALLISTIC BOMB
	jp nz,mira_rayo_ancho		;42fb
	call mueve_bomba		;42fe   ; la bomba
	jp mueve_lo_demas		;4301
mira_rayo_ancho:
	ld a,(0e3b6h)		;4304   ; el arma principal: 0 la de serie, 1 H.S. CANNON, 2 WIDE BEAM, 3 BALLISTIC BOMB
	cp 002h		;4307   ; WIDE BEAM
	jp nz,mueve_lo_demas		;4309
	call mueve_rayo_ancho		;430c   ; el rayo ancho
mueve_lo_demas:
	call dispara		;430f   ; los disparos
	ld a,(0e2fbh)		;4312   ; vueltas hasta el suceso siguiente
	dec a			;4315   ; una vuelta menos hasta el suceso siguiente
	ld (0e2fbh),a		;4316   ; guarda vueltas hasta el suceso siguiente
	or a			;4319
	jp nz,mueve_enemigos		;431a   ; aun no toca
	call suceso		;431d   ; lee el suceso siguiente de la lista
	or a			;4320
	jp z,mueve_enemigos		;4321   ; 0: la ronda sigue
	call ronda_acabada		;4324   ; 1: se ha acabado
	ret			;4327
mueve_enemigos:
	call avanza_tandas		;4328   ; las tandas
	call mueve_todos_los_enemigos		;432b   ; los enemigos
	ld a,(0e2feh)		;432e   ; el fondo: el suelo cada 2 vueltas, la base y su franja cada 4, el horizonte cada 8
	push af			;4331
	and 001h		;4332   ; una de cada dos
	jp z,mira_franja_de_la_base		;4334
	ld a,(0e002h)		;4337   ; por que columna del dibujo va
	call corre_suelo		;433a   ; corre las tres filas de abajo
	ld a,(0e002h)		;433d   ; la columna del suelo que toca, de 0 a 5
	inc a			;4340
	ld (0e002h),a		;4341   ; guarda la columna del suelo que toca, de 0 a 5
	cp 006h		;4344   ; el dibujo del suelo tiene seis columnas y se repite
	jp c,mira_franja_de_la_base		;4346
	xor a			;4349
	ld (0e002h),a		;434a   ; la columna del suelo que toca, de 0 a 5: a cero
mira_franja_de_la_base:
	pop af			;434d
	push af			;434e
	and 003h		;434f   ; una de cada cuatro
	cp 002h		;4351
	jp nz,mira_horizonte		;4353
	ld a,(0e006h)		;4356   ; lo que le queda a la base por cruzar la pantalla, de 32 a 0
	cp 019h		;4359   ; las primeras ocho veces entra la base
	jp c,sin_base		;435b   ; ya ha entrado entera
	ld hl,0e006h		;435e   ; que columna de la base toca
	ld a,020h		;4361   ; 32 menos lo que falta
	sub (hl)			;4363
	jp corre_franja		;4364
sin_base:
	ld a,0ffh		;4367   ; no hay base que pintar
corre_franja:
	call corre_medio		;4369   ; corre las dos filas y pinta la columna de la derecha
	ld a,(0e006h)		;436c   ; lo que le queda a la base por cruzar la pantalla, de 32 a 0
	or a			;436f   ; si no hay base cruzando
	jp z,cuenta_sin_uso		;4370
	ld hl,(0e009h)		;4373   ; donde va la base, en puntos
	ld bc,0fff8h		;4376   ; ocho puntos a la izquierda, como el dibujo
	add hl,bc			;4379
	ld (0e009h),hl		;437a   ; guarda donde va la base, en puntos
	ld hl,0e006h		;437d   ; lo que le queda a la base por cruzar la pantalla, de 32 a 0
	dec (hl)			;4380   ; uno menos
cuenta_sin_uso:
	ld a,(0e008h)		;4381   ; siempre es cero: nadie la carga
	or a			;4384
	jp z,mira_horizonte		;4385
	ld hl,0e008h		;4388   ; una cuenta que nadie pone distinta de cero
	dec (hl)			;438b   ; uno menos
mira_horizonte:
	pop af			;438c
	push af			;438d
	and 007h		;438e   ; una de cada ocho
	jp nz,espera_interrupcion		;4390
	ld a,(0e001h)		;4393   ; la columna del horizonte que toca, de 0 a 5
	call corre_horizonte		;4396   ; corre la fila del horizonte
	ld a,(0e001h)		;4399   ; la columna del horizonte que toca, de 0 a 5
	inc a			;439c
	ld (0e001h),a		;439d   ; guarda la columna del horizonte que toca, de 0 a 5
	cp 006h		;43a0   ; seis columnas y vuelta a empezar
	jp c,espera_interrupcion		;43a2   ; aun no
	xor a			;43a5
	ld (0e001h),a		;43a6   ; la columna del horizonte que toca, de 0 a 5: a cero
espera_interrupcion:
	ld a,(0e397h)		;43a9   ; interrupciones desde la ultima vuelta
	cp 002h		;43ac   ; dos interrupciones por vuelta
	jp c,espera_interrupcion		;43ae   ; aun no
	ld hl,0e396h		;43b1   ; la cuenta que hace de azar
	inc (hl)			;43b4   ; el azar avanza uno por vuelta
	pop af			;43b5
	inc a			;43b6
	ld (0e2feh),a		;43b7   ; guarda la cuenta de vueltas del vuelo
	jp vuelta_del_vuelo		;43ba   ; y otra vuelta

; ----------------------------------------------------------------------
; DATOS txt_record: "HISCORE" y los dos ceros fijos: los puntos se cuentan de
;   cien en cien
;   0x43bd..0x43c8  (11 bytes)
DATA_txt_record:
	defb 048h,049h,053h,043h,04fh,052h,045h,000h	; 43bd  HISCORE.
	defb 030h,030h,000h	; 43c5

; ======================================================================
; CODIGO 0x43c8..0x4638  (624 bytes)
; ======================================================================


pinta_marcadores:
	call pinta_ronda_y_puntos		;43c8   ; ronda, puntos y vidas
	call pinta_objetos		;43cb   ; los objetos que se llevan
	ld c,0f1h		;43ce   ; blanco sobre negro
	push bc			;43d0
	ld c,016h		;43d1   ; fila 22
	ld e,001h		;43d3   ; columna 1
	ld hl,043bdh		;43d5   ; "HISCORE"
	call escribe_texto		;43d8   ; el texto HL en la columna E, fila C, del color de la pila
	pop bc			;43db
	ld c,081h		;43dc   ; en rojo
	push bc			;43de
	ld c,017h		;43df   ; la fila de abajo
	ld e,006h		;43e1   ; detras de las cinco cifras
	ld hl,043c5h		;43e3   ; los dos ceros de detras
	call escribe_texto		;43e6   ; el texto HL en la columna E, fila C, del color de la pila
	pop bc			;43e9
	ld c,081h		;43ea
	push bc			;43ec
	ld c,017h		;43ed
	push bc			;43ef
	ld c,001h		;43f0   ; cinco cifras, desde la columna 1
	ld e,005h		;43f2
	ld hl,(0e3a5h)		;43f4   ; el record, en centenas
	call escribe_numero		;43f7   ; HL en decimal, con E cifras y ceros delante
	pop bc			;43fa
	pop bc			;43fb
	ret			;43fc
empieza_ronda:		; Apunta por donde empieza la ronda y si hay suelo
	ld a,(0e3a1h)		;43fd   ; la ronda, desde 0
	or a			;4400   ; mira si es cero
	jp z,ronda_sin_suelo		;4401   ; la ronda 1 empieza en el espacio
	ld a,001h		;4404   ; las demas, sobre el suelo
	jp apunta_ronda		;4406
ronda_sin_suelo:
	xor a			;4409
apunta_ronda:
	ld (0e000h),a		;440a   ; hay suelo (1) o solo cielo (0): a cero
	xor a			;440d
	ld (0e396h),a		;440e   ; el azar vuelve a empezar en cada ronda: a la misma jugada, los mismos enemigos
	ld (0e2ebh),a		;4411   ; enemigos derribados: a cero
	ld hl,(0e2f7h)		;4414   ; por donde va la lista de la ronda
	ld (0e2f9h),hl		;4417   ; para seguir desde aqui: se queda el puntero de la lista
	ret			;441a
prepara_vuelo:		; Pantalla, dibujos y variables
	call limpia_pantalla		;441b   ; SCREEN 2, sin sprites y apagada hasta que todo este puesto
	call carga_dibujos_del_vuelo		;441e   ; caracteres y sprites
	ld a,061h		;4421   ; 0x61: 97 vueltas hasta el primer suceso
	ld (0e2fbh),a		;4423   ; vueltas hasta el suceso siguiente: 0x61
	ld a,001h		;4426   ; los efectos del vuelo
	ld (0eafah),a		;4428   ; que tabla de efectos: 1 el vuelo, 0 la pelea: 1
	ld a,002h		;442b   ; 2: invulnerable al salir
	ld (0e399h),a		;442d   ; el estado del jugador: 2
	ld a,03ch		;4430   ; a media altura
	ld (0e39bh),a		;4432   ; la y del jugador: 0x3C
	xor a			;4435   ; a cero todo lo demas
	ld (0e2eeh),a		;4436   ; en que esta el arma grande: 0 nada, 1 en marcha, 2 estallando: a cero
	ld (0e005h),a		;4439   ; vueltas hasta el siguiente disparo con el boton apretado: a cero
	ld (0e2e9h),a		;443c   ; vueltas hasta que el canon principal pueda repetir: a cero
	ld (0e2eah),a		;443f   ; vueltas hasta que los rayos auxiliares puedan repetir: a cero
	ld (0e008h),a		;4442   ; una cuenta que nadie pone distinta de cero: a cero
	ld (0e007h),a		;4445   ; la columna del suelo del fondo, de 0 a 5: a cero
	ld (0e006h),a		;4448   ; lo que le queda a la base por cruzar la pantalla, de 32 a 0: a cero
	ld (0e002h),a		;444b   ; la columna del suelo que toca, de 0 a 5: a cero
	ld (0e001h),a		;444e   ; la columna del horizonte que toca, de 0 a 5: a cero
	ld (0e39ah),a		;4451   ; pegado a la izquierda
	ld c,000h		;4454   ; los 20 disparos, los 29 enemigos y las 8 tandas
	ld de,002dbh		;4456   ; 0x2DB bytes
	ld hl,0e00eh		;4459   ; la zona de los objetos: disparos, enemigos y tandas
	call rellena_memoria		;445c   ; DE bytes de valor C desde HL
	xor a			;445f
reparte_sprites:		; Cada enemigo tiene su sitio fijo en la tabla de sprites
	cp 01dh		;4460   ; 29 enemigos
	jp nc,pinta_el_paisaje		;4462   ; ya estan todos
	ld l,a			;4465
	ld h,000h		;4466
	ld de,0000fh		;4468   ; quince bytes cada uno
	ld (0e2ffh),a		;446b   ; guarda que objeto se prepara
	push af			;446e
	call multiplica_16		;446f   ; por 15
	ld bc,0e0ffh		;4472   ; el hueco de sprite del enemigo 0
	add hl,bc			;4475
	ld a,(0e2ffh)		;4476   ; que objeto se prepara
	add a,a			;4479   ; cuatro bytes por sprite
	add a,a			;447a
	add a,00ch		;447b   ; detras de los tres sprites del robot
	ld (hl),a			;447d
	pop af			;447e
	inc a			;447f
	jp reparte_sprites		;4480   ; y otra vuelta
pinta_el_paisaje:
	call carga_decorado		;4483   ; el decorado de la ronda
	call pinta_suelo		;4486   ; y el suelo, puesto
	ret			;4489

; ----------------------------------------------------------------------
; ===== LA LISTA DE LA RONDA =====
; Dos bytes por suceso. El primero: de 1 a 0x15, tanda de enemigos de esa especie, con el nivel en los dos bits altos; de 0x16 a 0x29, base, con clase (de cuatro en cuatro), nivel (los dos bits bajos) y contrarios en los bits altos; 0x2A, la base final; 0x2B, empieza el suelo; mas, se acaba; 255, fin de la ronda.
; El segundo: las vueltas hasta el suceso siguiente (los seis bits altos) y cuantos enemigos (los dos bajos); en las bases, los tres objetos que se ofrecen.
; ----------------------------------------------------------------------
suceso:		; Lee el suceso siguiente; devuelve 1 si la ronda se ha acabado
	ld hl,(0e2f7h)		;448a   ; por donde va la lista de la ronda
	inc hl			;448d   ; el segundo byte
	ld e,(hl)			;448e
	ld hl,0e301h		;448f   ; el segundo byte del suceso
	ld (hl),e			;4492
	ld a,e			;4493
	and 0fch		;4494   ; los seis bits altos, sin correr: de cuatro en cuatro vueltas
	ld (0e2fbh),a		;4496   ; guarda vueltas hasta el suceso siguiente
	ld hl,(0e2f7h)		;4499   ; por donde va la lista de la ronda
	inc hl			;449c
	inc hl			;449d
	ld (0e2f7h),hl		;449e   ; dos bytes adelante
	dec hl			;44a1
	dec hl			;44a2
	ld c,(hl)			;44a3   ; el primer byte
	ld a,c			;44a4
	inc a			;44a5   ; 255: no hay mas
	jp nz,mira_el_tipo		;44a6
	ld a,(0e3a0h)		;44a9   ; si es la base final
	or a			;44ac   ; en la ronda 8, si la base final se ha dejado pasar...
	jp nz,repite_la_base		;44ad
	ld a,001h		;44b0   ; 1: ronda acabada
	ret			;44b2
repite_la_base:		; ...vuelve atras dos sucesos: la base final sale otra vez, hasta que se entre en ella
	ld hl,(0e2f7h)		;44b3   ; por donde va la lista de la ronda
	dec hl			;44b6
	dec hl			;44b7
	dec hl			;44b8
	dec hl			;44b9
	ld (0e2f7h),hl		;44ba   ; guarda por donde va la lista de la ronda
	xor a			;44bd
	ret			;44be
mira_el_tipo:
	ld a,c			;44bf   ; quita los dos bits altos
	and 03fh		;44c0   ; solo el tipo
	cp 016h		;44c2   ; 0x16
	jp c,pon_tanda		;44c4   ; menos: una tanda de enemigos
	ld a,c			;44c7
	and 03fh		;44c8   ; solo el tipo
	cp 02bh		;44ca   ; 0x2B
	jp c,pon_base		;44cc   ; menos: una base
	cp 02bh		;44cf   ; 0x2B justo: empieza el suelo
	jp nz,sin_suelo		;44d1
	ld a,001h		;44d4   ; suelo
	jp pon_suelo		;44d6
sin_suelo:
	xor a			;44d9
pon_suelo:
	ld (0e000h),a		;44da   ; hay suelo (1) o solo cielo (0): a cero
	xor a			;44dd   ; los dibujos del fondo, desde la columna 0
	ld (0e002h),a		;44de   ; la columna del suelo que toca, de 0 a 5: a cero
	ld (0e007h),a		;44e1   ; la columna del suelo del fondo, de 0 a 5: a cero
	ld (0e001h),a		;44e4   ; la columna del horizonte que toca, de 0 a 5: a cero
	ret			;44e7
pon_base:		; Una base: pelea y objetos
	ld a,e			;44e8   ; el segundo byte, en tres trozos
	rlca			;44e9
	rlca			;44ea
	rlca			;44eb
	and 007h		;44ec   ; los tres bits altos: el primer objeto, de 0 a 7
	ld (0e3ach),a		;44ee   ; guarda el primer objeto que se ofrece
	ld a,e			;44f1   ; los tres siguientes
	rrca			;44f2   ; entre 4
	rrca			;44f3
	and 03fh		;44f4
	and 007h		;44f6   ; de 0 a 7
	add a,003h		;44f8   ; mas 3: de 3 a 10
	ld (0e3adh),a		;44fa   ; guarda el segundo objeto que se ofrece
	ld a,e			;44fd
	and 003h		;44fe   ; los dos bajos
	add a,006h		;4500   ; mas 6: de 6 a 9
	ld (0e3aeh),a		;4502   ; guarda el tercer objeto que se ofrece
	ld a,090h		;4505   ; 144 vueltas para que la base cruce
	ld (0e2fbh),a		;4507   ; vueltas hasta el suceso siguiente: 0x90
	ld a,020h		;450a   ; 32 pasos de ocho puntos
	ld (0e006h),a		;450c   ; lo que le queda a la base por cruzar la pantalla, de 32 a 0: 0x20
	ld hl,0010ch		;450f   ; entra por la derecha, a 268 puntos
	ld (0e009h),hl		;4512   ; guarda donde va la base, en puntos
	ld a,c			;4515   ; los tres bits altos del primer byte...
	rlca			;4516
	rlca			;4517
	rlca			;4518
	and 007h		;4519   ; tres bits
	or 001h		;451b   ; ...con el de abajo siempre a 1: 1, 3, 5 o 7 contrarios
	ld (0e3b4h),a		;451d   ; guarda los contrarios que quedan
	ld a,c			;4520
	and 03fh		;4521   ; el tipo, sin el numero de contrarios
	cp 02ah		;4523   ; 0x2A
	jp nz,clase_y_nivel		;4525   ; una base cualquiera
	ld a,001h		;4528   ; la base final
	ld (0e3a0h),a		;452a   ; si es la base final: 1
	ld a,004h		;452d   ; cuatro contrarios
	ld (0e3b4h),a		;452f   ; los contrarios que quedan: 4
	ld a,019h		;4532   ; como si fuera la 0x19: clase 0, nivel 3
clase_y_nivel:
	sub 016h		;4534   ; desde 0x16
	push af			;4536   ; de cuatro en cuatro
	rrca			;4537   ; entre 4
	rrca			;4538
	and 03fh		;4539
	ld (0e3b3h),a		;453b   ; la clase
	pop af			;453e
	and 003h		;453f   ; el nivel
	ld (0e3b2h),a		;4541   ; guarda el nivel del contrario
	xor a			;4544
	ret			;4545
pon_tanda:		; Una tanda de enemigos, en el primer hueco libre
	ld de,0e2b1h		;4546   ; la tanda 0
	ld a,008h		;4549   ; ocho huecos
mira_hueco:
	dec a			;454b
	ld (0e300h),a		;454c   ; guarda cuantas tandas quedan por mirar
	inc a			;454f
	ret z			;4550   ; no hay hueco: la tanda se pierde
	ld hl,00004h		;4551   ; la especie, y el nivel en los dos bits altos
	add hl,de			;4554
	ld a,(hl)			;4555
	or a			;4556   ; libre
	jp z,llena_tanda		;4557   ; libre: aqui
	ld a,(0e300h)		;455a   ; cuantas tandas quedan por mirar
	cp 001h		;455d   ; el septimo se machaca aunque este ocupado: el octavo no se usa nunca
	jp nz,hueco_siguiente		;455f   ; sigue buscando
llena_tanda:
	ld a,c			;4562
	ld hl,00004h		;4563   ; la especie, y el nivel en los dos bits altos
	add hl,de			;4566
	ld (hl),a			;4567   ; especie y nivel, como vienen en la lista
	and 03fh		;4568   ; la especie, sin el nivel
	dec a			;456a   ; la ficha de la especie, diez bytes
	ld l,a			;456b
	ld h,000h		;456c
	add hl,hl			;456e   ; por 2
	ld c,l			;456f
	ld b,h			;4570
	add hl,hl			;4571   ; por 8
	add hl,hl			;4572
	add hl,bc			;4573   ; mas 2: por 10
	ld bc,0b994h		;4574   ; diez bytes por especie, de la 1 a la 20: y mas alta, entre cuantas, color, como salen, tres cantidades y tres ritmos
	add hl,bc			;4577   ; su ficha
	ld c,l			;4578
	ld b,h			;4579
	ld hl,00003h		;457a   ; byte 3 de la ficha: como salen
	add hl,bc			;457d
	ld a,(hl)			;457e
	ld hl,00002h		;457f   ; como salen: 0, a ratos; 1, de seguido; 2, en fila
	add hl,de			;4582
	ld (hl),a			;4583
	ex de,hl			;4584
	ld (0e302h),hl		;4585   ; guarda la tanda que se llena
	ld hl,0e301h		;4588   ; el segundo byte del suceso
	ld e,(hl)			;458b
	ld a,e			;458c
	and 003h		;458d   ; cuantos: de 0 a 3
	push af			;458f
	or a			;4590
	jp z,uno_solo		;4591   ; 0: uno solo
	dec a			;4594   ; 1 a 3: los bytes 4, 5 y 6 de la ficha
	ld l,a			;4595
	ld h,000h		;4596
	add hl,bc			;4598
	inc hl			;4599
	inc hl			;459a
	inc hl			;459b
	inc hl			;459c
	ld a,(hl)			;459d
	jp apunta_cuantos		;459e
uno_solo:
	ld a,001h		;45a1   ; solo uno
apunta_cuantos:
	ld hl,(0e302h)		;45a3   ; la tanda que se llena
	ex de,hl			;45a6
	ld hl,00003h		;45a7   ; los que quedan por salir
	add hl,de			;45aa
	ld (hl),a			;45ab
	pop af			;45ac
	or a			;45ad
	jp z,sale_ya		;45ae   ; uno solo: sale en seguida
	dec a			;45b1
	ld l,a			;45b2
	ld h,000h		;45b3
	add hl,bc			;45b5
	ld bc,00007h		;45b6   ; bytes 7, 8 y 9: cada cuantas vueltas sale uno
	add hl,bc			;45b9
	ld a,(hl)			;45ba
	jp apunta_ritmo		;45bb
sale_ya:
	ld a,001h		;45be   ; a la vuelta siguiente
apunta_ritmo:
	ld hl,00006h		;45c0   ; vueltas entre uno y otro
	add hl,de			;45c3
	ld (hl),a			;45c4
	ld hl,00005h		;45c5   ; vueltas hasta el siguiente
	add hl,de			;45c8
	ld (hl),a			;45c9
	xor a			;45ca   ; 0: la ronda sigue
	ret			;45cb
hueco_siguiente:
	ld hl,00007h		;45cc   ; siete bytes por tanda
	add hl,de			;45cf
	ex de,hl			;45d0
	jp mira_hueco		;45d1   ; y otra vuelta
avanza_tandas:		; Baja la cuenta de cada tanda, y se para en la primera que toque: como mucho un enemigo por vuelta
	ld hl,00000h		;45d4
	ld (0e2fch),hl		;45d7   ; guarda la tanda que saca un enemigo en esta vuelta
	ld de,0e2aah		;45da   ; la tanda 0, menos una
	ld c,008h		;45dd   ; ocho
mira_tanda:
	ld hl,00007h		;45df   ; la tanda siguiente
	add hl,de			;45e2
	ex de,hl			;45e3
	ld hl,00004h		;45e4   ; la especie, y el nivel en los dos bits altos
	add hl,de			;45e7
	ld a,(hl)			;45e8
	or a			;45e9   ; vacia
	jp z,tanda_siguiente		;45ea   ; esa no tiene nada
	ld hl,00005h		;45ed   ; vueltas hasta el siguiente
	add hl,de			;45f0
	dec (hl)			;45f1   ; uno menos
	ld a,(hl)			;45f2
	inc a			;45f3   ; hasta pasar de cero
	jp nz,tanda_siguiente		;45f4   ; aun no le toca
	ld l,e			;45f7
	ld h,d			;45f8   ; esta saca uno ahora
	ld (0e2fch),hl		;45f9   ; guarda la tanda que saca un enemigo en esta vuelta
	ld hl,00004h		;45fc   ; la especie, y el nivel en los dos bits altos
	add hl,de			;45ff
	ld a,(hl)			;4600
	ld (0e00dh),a		;4601   ; especie y nivel del que sale
	ld hl,00006h		;4604   ; vueltas entre uno y otro
	add hl,de			;4607
	ld a,(hl)			;4608
	ld hl,00005h		;4609   ; vueltas hasta el siguiente
	add hl,de			;460c
	ld (hl),a			;460d   ; la cuenta, otra vez a su intervalo
	ld c,a			;460e
	ld hl,00002h		;460f   ; como salen: 0, a ratos; 1, de seguido; 2, en fila
	add hl,de			;4612
	ld a,(hl)			;4613   ; 0: a ratos
	or a			;4614   ; los demas, siempre igual
	jp nz,uno_menos		;4615   ; sin azar
	ld hl,00005h		;4618   ; vueltas hasta el siguiente
	add hl,de			;461b
	ld a,(0e396h)		;461c   ; la cuenta que hace de azar
	inc a			;461f   ; un numero de azar mas
	ld (0e396h),a		;4620   ; guarda la cuenta que hace de azar
	and c			;4623   ; recortado con el intervalo
	add a,(hl)			;4624   ; y sumado: entre una y dos veces
	ld (hl),a			;4625
uno_menos:
	ld hl,00003h		;4626   ; los que quedan por salir
	add hl,de			;4629   ; uno menos en la tanda
	dec (hl)			;462a   ; uno menos
	ret nz			;462b   ; aun quedan
	ld hl,00004h		;462c   ; la especie, y el nivel en los dos bits altos
	add hl,de			;462f
	ld (hl),000h		;4630   ; la tanda se acaba
	ret			;4632
tanda_siguiente:
	dec c			;4633
	jp nz,mira_tanda		;4634   ; y la siguiente
	ret			;4637

; ----------------------------------------------------------------------
; DATOS avance_x: Lo que se mueve en x por direccion (0 a 9, como en un
;   teclado numerico)
;   0x4638..0x4642  (10 bytes)
DATA_avance_x:
	defb 000h,0feh,000h,002h,0feh,000h,002h,0feh,000h,002h	; 4638  ..........

; ----------------------------------------------------------------------
; DATOS avance_y: Lo mismo en y
;   0x4642..0x464c  (10 bytes)
DATA_avance_y:
	defb 000h,002h,002h,002h,000h,000h,000h,0feh,0feh,0feh	; 4642  ..........

; ======================================================================
; CODIGO 0x464c..0x4707  (187 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== EL JUGADOR, VOLANDO =====
; ----------------------------------------------------------------------
mueve_jugador:		; El robot en vuelo; devuelve distinto de cero si ha pasado algo fuera (base o fin)
	ld a,007h		;464c   ; blanco: el color normal
	ld (0e003h),a		;464e   ; el color del robot: 7
	ld a,(0e399h)		;4651   ; el estado del jugador
	cp 003h		;4654   ; 3: estallando
	jp z,estallando		;4656   ; no se mueve
	ld hl,0e39fh		;4659   ; hacia donde va o mira el jugador
	ld c,(hl)			;465c
	ld b,000h		;465d
	ld hl,05fceh		;465f   ; las piernas, segun hacia donde va
	add hl,bc			;4662
	ld a,(hl)			;4663
	ld (0e00bh),a		;4664   ; guarda el dibujo de las piernas
	ld a,(0e399h)		;4667   ; el estado del jugador
	cp 002h		;466a   ; 2: recien salido, invulnerable
	jp nz,calcula_avance		;466c   ; vivo y vulnerable: nada que parpadear
	ld a,(0e39eh)		;466f   ; vueltas que lleva el jugador en ese estado
	cp 065h		;4672   ; cien vueltas
	jp c,parpadea		;4674   ; aun invulnerable
	ld a,001h		;4677   ; 1: ya se le puede dar
	ld (0e399h),a		;4679   ; el estado del jugador: 1
parpadea:
	ld a,(0e39eh)		;467c   ; vueltas que lleva el jugador en ese estado
	and 001h		;467f   ; una vuelta si y otra no
	jp z,calcula_avance		;4681   ; esta vuelta, en blanco
	ld a,008h		;4684   ; en rojo
	ld (0e003h),a		;4686   ; el color del robot: 8
calcula_avance:
	ld a,(0e3b5h)		;4689   ; 0 o 1: cuantas veces se dobla el avance
	push af			;468c
	ld hl,0e39fh		;468d   ; hacia donde va o mira el jugador
	ld c,(hl)			;4690
	ld b,000h		;4691
	ld hl,04642h		;4693   ; lo mismo en y
	add hl,bc			;4696   ; lo que se mueve en y
	ld a,(hl)			;4697
	pop bc			;4698
	call dobla_a		;4699   ; con HYPER JET, el doble
	ld e,a			;469c   ; a E, el avance en y
	ld a,(0e3b5h)		;469d   ; HYPER JET: el doble de velocidad
	push af			;46a0
	ld hl,0e39fh		;46a1   ; hacia donde va o mira el jugador
	ld c,(hl)			;46a4
	ld b,000h		;46a5
	ld hl,04638h		;46a7   ; lo que se mueve en x por direccion (0 a 9, como en un teclado numerico)
	add hl,bc			;46aa
	ld a,(hl)			;46ab   ; lo que se mueve en x
	pop bc			;46ac
	call dobla_a		;46ad   ; tambien doblado
	call vuela_o_entra		;46b0   ; lo mueve, o entra en la base
	or a			;46b3   ; no ha entrado
	jp z,pinta_jugador		;46b4   ; volando
	call calla_todo		;46b7   ; calla la musica
	ld hl,08000h		;46ba   ; el efecto de entrar
	ld (0eaf4h),hl		;46bd   ; guarda los efectos pedidos, uno por bit
	call pelea		;46c0   ; la pelea entera
	push af			;46c3   ; guarda lo que ha pasado
	call calla_todo		;46c4   ; callada la pelea
	pop af			;46c7
	ret			;46c8
estallando:
	ld a,(0e39eh)		;46c9   ; vueltas que lleva el jugador en ese estado
	cp 01fh		;46cc   ; 31 vueltas estallando
	jp c,sigue_estallando		;46ce   ; aun dura la explosion
	call sin_objetos		;46d1   ; fuera todos los objetos
	call pinta_marcadores		;46d4   ; y se ve en el marcador
	ld a,0ffh		;46d7   ; una vida menos
	call suma_vidas		;46d9   ; A vidas mas (255 quita una)
	or a			;46dc   ; quedan
	jp nz,otra_vida		;46dd   ; queda alguna
	ld a,004h		;46e0   ; 4: sin vidas
	ret			;46e2
otra_vida:
	ld a,002h		;46e3   ; invulnerable otra vez
	ld (0e399h),a		;46e5   ; el estado del jugador: 2
	ld a,0ffh		;46e8   ; 255: la suma de abajo la deja en 0
	ld (0e39eh),a		;46ea   ; vueltas que lleva el jugador en ese estado: 0xFF
	jp pinta_jugador		;46ed
sigue_estallando:
	xor a			;46f0   ; no dispara
	ld (0e004h),a		;46f1   ; el boton: a cero
	ld a,008h		;46f4   ; rojo
	ld (0e003h),a		;46f6   ; el color del robot: 8
	ld a,028h		;46f9   ; el dibujo de la explosion
	ld (0e00bh),a		;46fb   ; el dibujo de las piernas: 0x28
pinta_jugador:
	call pinta_robot		;46fe   ; los sprites del robot
	ld hl,0e39eh		;4701   ; vueltas que lleva el jugador en ese estado
	inc (hl)			;4704   ; una vuelta mas en este estado
	xor a			;4705   ; 0: sigue el vuelo
	ret			;4706

; ----------------------------------------------------------------------
; DATOS disparo_x: Lo que avanza un disparo en x, por direccion: 0 arriba y en
;   el sentido del reloj
;   0x4707..0x470f  (8 bytes)

; ----------------------------------------------------------------------
; ===== LOS DISPAROS =====
; ----------------------------------------------------------------------
DATA_disparo_x:
	defb 000h,008h,008h,008h,000h,0f8h,0f8h,0f8h	; 4707  ........

; ----------------------------------------------------------------------
; DATOS disparo_y: Lo mismo en y
;   0x470f..0x4717  (8 bytes)
DATA_disparo_y:
	defb 0f8h,0f8h,000h,008h,008h,008h,000h,0f8h	; 470f  ........

; ======================================================================
; CODIGO 0x4717..0x48c6  (431 bytes)
; ======================================================================


dispara:
	ld a,(0e2e9h)		;4717   ; vueltas hasta que el canon principal pueda repetir
	or a			;471a   ; mira si es cero
	jp z,baja_espera_de_rayos		;471b
	ld hl,0e2e9h		;471e   ; vueltas hasta que el canon principal pueda repetir
	dec (hl)			;4721   ; uno menos
baja_espera_de_rayos:
	ld a,(0e2eah)		;4722   ; vueltas hasta que los rayos auxiliares puedan repetir
	or a			;4725   ; mira si es cero
	jp z,mira_boton		;4726
	ld hl,0e2eah		;4729   ; vueltas hasta que los rayos auxiliares puedan repetir
	dec (hl)			;472c   ; uno menos
mira_boton:
	ld a,(0e004h)		;472d   ; el boton
	or a			;4730   ; mira si es cero
	jp nz,espera_repeticion		;4731   ; apretado
	xor a			;4734   ; al soltarlo la cuenta vuelve a cero: dando golpecitos se dispara mas a menudo
	ld (0e005h),a		;4735   ; vueltas hasta el siguiente disparo con el boton apretado: a cero
	jp mueve_disparos		;4738   ; y los que haya siguen su camino
espera_repeticion:
	ld a,(0e005h)		;473b   ; vueltas hasta el siguiente disparo con el boton apretado
	or a			;473e   ; mira si es cero
	jp z,disparo_nuevo		;473f   ; toca disparar
	ld hl,0e005h		;4742   ; vueltas hasta el siguiente disparo con el boton apretado
	dec (hl)			;4745   ; uno menos
	jp mueve_disparos		;4746   ; y los que haya siguen su camino
disparo_nuevo:
	ld a,010h		;4749   ; con el boton apretado, uno cada 17 vueltas
	ld (0e005h),a		;474b   ; vueltas hasta el siguiente disparo con el boton apretado: 0x10
	ld de,0e002h		;474e   ; desde el primero de los veinte, menos uno
	ld a,014h		;4751   ; veinte
	ld (0e306h),a		;4753   ; disparos por mirar: 0x14
	ld hl,0e3b7h		;4756   ; el juego de rayos auxiliares
	ld l,(hl)			;4759
	ld h,000h		;475a
	ld c,l			;475c
	ld b,h			;475d   ; por 9
	add hl,hl			;475e   ; por 8
	add hl,hl			;475f
	add hl,hl			;4760
	add hl,bc			;4761
	ld a,(0e2e9h)		;4762   ; el canon descansa: se salta el primero de la lista
	or a			;4765
	jp z,canon_listo		;4766   ; puede disparar
	ld a,001h		;4769   ; se salta la primera direccion
	jp elige_lista		;476b
canon_listo:
	xor a			;476e
elige_lista:
	ld b,a			;476f
	ld a,(0e3b6h)		;4770   ; 0 y 1, canon; 2 y 3 llevan arma grande
	rrca			;4773   ; la mitad
	and 07fh		;4774   ; la mitad: 0 o 1
	or b			;4776   ; y tampoco sale el del canon
	ld c,a			;4777
	ld b,000h		;4778
	add hl,bc			;477a
	ld bc,04197h		;477b   ; la lista de direcciones
	add hl,bc			;477e
	ld (0e307h),hl		;477f   ; guarda por donde va la lista de direcciones
busca_disparo_libre:
	ld hl,0000ch		;4782   ; el disparo siguiente
	add hl,de			;4785
	ex de,hl			;4786
	ex de,hl			;4787
	ld (0e304h),hl		;4788   ; guarda el disparo que se mira
	ex de,hl			;478b
	ld a,(de)			;478c
	or a			;478d
	jp nz,disparo_siguiente		;478e   ; ocupado
	ld hl,(0e307h)		;4791   ; por donde va la lista de direcciones
	ld a,(hl)			;4794   ; la direccion que toca
	inc hl			;4795
	ld (0e307h),hl		;4796   ; guarda por donde va la lista de direcciones
	ld hl,00001h		;4799   ; la direccion
	add hl,de			;479c
	ld (hl),a			;479d
	ld (0e309h),a		;479e   ; guarda la direccion del disparo
	cp 0ffh		;47a1   ; 255: no hay mas
	jp nz,pon_disparo		;47a3   ; es una direccion
	ld a,010h		;47a6   ; 16 vueltas sin rayos auxiliares
	ld (0e2eah),a		;47a8   ; vueltas hasta que los rayos auxiliares puedan repetir: 0x10
	jp mueve_disparos		;47ab
pon_disparo:
	ld l,a			;47ae
	ld h,000h		;47af
	ld bc,04707h		;47b1   ; lo que avanza un disparo en x, por direccion: 0 arriba y en el sentido del reloj
	add hl,bc			;47b4   ; cuanto avanza en x
	ld b,(hl)			;47b5
	ld hl,00006h		;47b6   ; lo que avanza en x
	add hl,de			;47b9
	ld (hl),b			;47ba
	cp 002h		;47bb   ; 2: el de frente, el canon
	jp nz,rayo_auxiliar		;47bd   ; es uno de los auxiliares
	ld a,(0e3b6h)		;47c0   ; el arma principal: 0 la de serie, 1 H.S. CANNON, 2 WIDE BEAM, 3 BALLISTIC BOMB
	ld b,a			;47c3
	ld hl,00008h		;47c4   ; ocho vueltas entre disparo y disparo...
	call divide_por_dos		;47c7   ; ...o cuatro con H.S. CANNON
	ld a,l			;47ca
	ld (0e2e9h),a		;47cb   ; guarda vueltas hasta que el canon principal pueda repetir
	ld hl,(0eaf4h)		;47ce   ; los efectos pedidos, uno por bit
	ex de,hl			;47d1
	ld a,(0e3b6h)		;47d2   ; el arma principal: 0 la de serie, 1 H.S. CANNON, 2 WIDE BEAM, 3 BALLISTIC BOMB
	ld b,a			;47d5
	ld hl,00400h		;47d6   ; su efecto: el del bit 10, o el del bit 9 con H.S. CANNON
	call divide_por_dos		;47d9   ; HL partido por dos B veces
	ld a,e			;47dc   ; junto a los demas pedidos
	or l			;47dd
	ld l,a			;47de
	ld a,d			;47df
	or h			;47e0
	ld h,a			;47e1
	ld (0eaf4h),hl		;47e2   ; guarda los efectos pedidos, uno por bit
	ld hl,(0e304h)		;47e5   ; el disparo que se mira
	ex de,hl			;47e8
	ld hl,00006h		;47e9   ; lo que avanza en x
	add hl,de			;47ec
	ld a,(hl)			;47ed
	push af			;47ee
	ld a,(0e3b6h)		;47ef   ; el arma principal: 0 la de serie, 1 H.S. CANNON, 2 WIDE BEAM, 3 BALLISTIC BOMB
	ld b,a			;47f2
	pop af			;47f3
	call dobla_a		;47f4   ; el avance, doblado con H.S. CANNON: 16 puntos por vuelta
	ld (hl),a			;47f7
	ld a,002h		;47f8   ; 2: el del canon tambien borra los disparos enemigos
	ld (de),a			;47fa
	jp coloca_disparo		;47fb
rayo_auxiliar:
	ld a,(0e2eah)		;47fe   ; vueltas hasta que los rayos auxiliares puedan repetir
	or a			;4801   ; mira si es cero
	jp nz,mueve_disparos		;4802   ; aun descansan: se acabo por ahora
	ld a,001h		;4805   ; 1: solo da a enemigos
	ld (de),a			;4807
coloca_disparo:
	ld a,(0e309h)		;4808   ; la direccion del disparo
	ld l,a			;480b
	ld h,000h		;480c
	ld bc,0470fh		;480e   ; lo mismo en y
	add hl,bc			;4811   ; cuanto avanza en y
	ld b,(hl)			;4812
	ld hl,00007h		;4813   ; lo que avanza en y
	add hl,de			;4816
	ld (hl),b			;4817
	cp 002h		;4818   ; el de frente
	jp nz,sale_adelantado		;481a
	ld hl,00000h		;481d   ; el canon sale de la x del robot
	jp coloca_x		;4820
sale_adelantado:
	ld hl,00008h		;4823   ; los auxiliares, ocho puntos mas adelante
coloca_x:
	ld c,a			;4826
	ld a,(0e39ah)		;4827   ; la x del jugador
	add a,l			;482a
	ld hl,00002h		;482b   ; la x del disparo
	add hl,de			;482e
	ld (hl),a			;482f
	ld hl,00003h		;4830   ; la y del disparo
	add hl,de			;4833
	ld a,(0e39bh)		;4834   ; la y del jugador
	add a,00ah		;4837   ; diez puntos mas abajo
	and 0f8h		;4839   ; a multiplos de ocho: se pinta con caracteres
	ld (hl),a			;483b
	ld a,c			;483c
	cp 002h		;483d   ; el de frente
	jp nz,sin_marca		;483f
	ld a,034h		;4842   ; un numero que no se vuelve a leer
	jp apunta_marca		;4844
sin_marca:
	xor a			;4847
apunta_marca:
	ld hl,0000ah		;4848   ; un 0x34 o un 0 que nadie lee
	add hl,de			;484b
	ld (hl),a			;484c
disparo_siguiente:
	ld a,(0e306h)		;484d   ; disparos por mirar
	dec a			;4850   ; veinte y acaba
	ld (0e306h),a		;4851   ; guarda disparos por mirar
	or a			;4854
	jp nz,busca_disparo_libre		;4855   ; el hueco siguiente

; ----------------------------------------------------------------------
; Los veinte disparos avanzan, miran si dan y se repintan
; ----------------------------------------------------------------------
mueve_disparos:
	ld de,0e002h		;4858   ; la columna del suelo que toca, de 0 a 5
	ex de,hl			;485b
	ld (0e304h),hl		;485c   ; guarda el disparo que se mira
	ld a,014h		;485f   ; veinte
mueve_un_disparo:
	ld hl,(0e304h)		;4861   ; el disparo que se mira
	ld bc,0000ch		;4864   ; doce bytes por disparo
	add hl,bc			;4867
	ld (0e304h),hl		;4868   ; guarda el disparo que se mira
	push af			;486b
	ld a,(hl)			;486c
	or a			;486d
	jp z,otro_disparo		;486e   ; parado
	push hl			;4871
	call borra_disparo		;4872   ; lo borra de donde estaba
	pop de			;4875
	ld hl,00002h		;4876   ; la x del disparo
	add hl,de			;4879
	push hl			;487a
	ld a,(hl)			;487b
	ld hl,00006h		;487c   ; lo que avanza en x
	add hl,de			;487f
	add a,(hl)			;4880   ; avanza en x
	pop hl			;4881
	ld (hl),a			;4882
	dec a			;4883
	cp 0f1h		;4884   ; a menos de 1 o a mas de 0xF1: fuera
	jp nc,disparo_fuera		;4886   ; se ha salido
	ld hl,00003h		;4889   ; la y del disparo
	add hl,de			;488c
	push hl			;488d
	ld a,(hl)			;488e
	ld hl,00007h		;488f   ; lo que avanza en y
	add hl,de			;4892
	add a,(hl)			;4893   ; avanza en y
	pop hl			;4894
	ld (hl),a			;4895
	cp 089h		;4896   ; por debajo del suelo
	jp nc,disparo_fuera		;4898   ; se ha salido
	ld a,(de)			;489b
	dec a			;489c   ; la fuerza: 0 los auxiliares, 1 el canon
	ld c,a			;489d
	push de			;489e
	push bc			;489f
	ld hl,00003h		;48a0   ; la y del disparo
	add hl,de			;48a3
	ld c,e			;48a4
	ld b,d			;48a5
	ld e,(hl)			;48a6
	ld hl,00002h		;48a7   ; la x del disparo
	add hl,bc			;48aa
	ld a,(hl)			;48ab
	pop bc			;48ac
	call mira_golpe		;48ad   ; si da en algo
	pop hl			;48b0
	or a			;48b1   ; no
	jp z,pinta_y_sigue		;48b2   ; sigue su camino
disparo_fuera:
	xor a			;48b5
	ld hl,(0e304h)		;48b6   ; el disparo que se mira
	ld (hl),a			;48b9
	jp otro_disparo		;48ba
pinta_y_sigue:
	call pinta_disparo		;48bd   ; lo pinta en su sitio nuevo
otro_disparo:
	pop af			;48c0
	dec a			;48c1
	jp nz,mueve_un_disparo		;48c2   ; el siguiente
	ret			;48c5

; ----------------------------------------------------------------------
; DATOS puntos_por_especie: Lo que vale cada especie, en centenas, de la 0 (un
;   disparo enemigo) a la 21 (la capsula)
;   0x48c6..0x48dc  (22 bytes)
DATA_puntos_por_especie:
	defb 000h,001h,003h,003h,002h,002h,002h,003h,004h,003h,004h,003h,002h,002h,004h,002h,002h,002h,003h,002h,004h,005h	; 48c6  ......................

; ======================================================================
; CODIGO 0x48dc..0x4b2c  (592 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== LOS ENEMIGOS =====
; Quince bytes cada uno, 29. El estado: 0 libre, 1 enemigo, 2 disparo enemigo, 3 capsula, 4 enemigo que aun no se deja dar, 5 estallando.
; ----------------------------------------------------------------------
mueve_todos_los_enemigos:
	ld hl,0e0efh		;48dc   ; el enemigo 0, menos uno
	ld (0e30eh),hl		;48df   ; guarda el enemigo que se mira
	ld a,01dh		;48e2   ; 29
mueve_un_enemigo:
	ld hl,(0e30eh)		;48e4   ; el enemigo que se mira
	ld bc,0000fh		;48e7   ; quince bytes cada uno
	add hl,bc			;48ea
	ex de,hl			;48eb
	ex de,hl			;48ec
	ld (0e30eh),hl		;48ed   ; guarda el enemigo que se mira
	ex de,hl			;48f0
	push af			;48f1
	ld a,(de)			;48f2
	or a			;48f3
	jp z,mira_si_sale		;48f4   ; hueco libre: por si hay que sacar uno
	ld hl,00003h		;48f7   ; el nivel
	add hl,de			;48fa
	ld a,(hl)			;48fb
	ld (0e30dh),a		;48fc   ; guarda el nivel del enemigo
	ld a,(de)			;48ff
	cp 005h		;4900   ; 5: estallando
	jp nz,mueve_segun_especie		;4902   ; esta vivo
	ld hl,00006h		;4905   ; las vueltas que lleva
	add hl,de			;4908
	ld a,(hl)			;4909
	cp 004h		;490a   ; cuatro vueltas de explosion
	jp c,dibujo_de_explosion		;490c   ; aun se ve la explosion
	ld a,(0e399h)		;490f   ; el estado del jugador
	push de			;4912
	dec a			;4913   ; solo puntua con el robot vivo y vulnerable
	jp nz,cuenta_derribo		;4914   ; invulnerable, no puntua
	ld hl,00002h		;4917   ; la especie
	add hl,de			;491a
	ld l,(hl)			;491b   ; los puntos de la especie
	ld h,000h		;491c
	ld bc,048c6h		;491e   ; lo que vale cada especie, en centenas, de la 0 (un disparo enemigo) a la 21 (la capsula)
	add hl,bc			;4921
	ld a,(0e30dh)		;4922   ; y uno mas (cien puntos) por cada nivel
	add a,(hl)			;4925
	ld l,a			;4926
	ld h,000h		;4927
	call suma_puntos		;4929   ; al marcador
cuenta_derribo:
	ld a,(0e2ebh)		;492c   ; enemigos derribados
	inc a			;492f   ; uno mas, puntue o no
	ld (0e2ebh),a		;4930   ; guarda enemigos derribados
	pop hl			;4933
	or a			;4934   ; cada 256, una vida
	jp z,sale_capsula		;4935   ; la 256
	ld a,(0e2ebh)		;4938   ; enemigos derribados
	and 03fh		;493b   ; cada 64, una bomba
	jp nz,desaparece		;493d   ; nada
sale_capsula:		; La explosion se convierte en capsula
	ld a,003h		;4940   ; 3: capsula, que no se puede romper
	ld hl,(0e30eh)		;4942   ; el enemigo que se mira
	ex de,hl			;4945
	ld (de),a			;4946
	ld hl,00002h		;4947   ; la especie
	add hl,de			;494a
	ld (hl),015h		;494b   ; la especie 21, que va recta a la izquierda
	ld hl,0000dh		;494d   ; el dibujo
	add hl,de			;4950
	ld a,(0e2ebh)		;4951   ; enemigos derribados
	ld (0e2ech),a		;4954   ; guarda la cuenta de derribados con que salio la capsula: 0, vida; si no, bomba
	or a			;4957
	jp z,capsula_de_vida		;4958   ; 0: es la de la vida
	ld a,0cch		;495b   ; el dibujo de la bomba
	jp pinta_capsula		;495d
capsula_de_vida:
	ld a,018h		;4960   ; el dibujo de la vida
pinta_capsula:
	ld (hl),a			;4962
	ld hl,0000bh		;4963   ; el color
	add hl,de			;4966
	ld (hl),00ah		;4967   ; amarillo
	jp enemigo_siguiente		;4969
desaparece:
	xor a			;496c
	ld (hl),a			;496d
	call quita_sprite_enemigo		;496e   ; quita su sprite
	jp enemigo_siguiente		;4971
dibujo_de_explosion:
	ld hl,00006h		;4974   ; las vueltas que lleva
	add hl,de			;4977
	ld a,(hl)			;4978   ; dos dibujos, dos vueltas cada uno
	rrca			;4979   ; la mitad
	and 07fh		;497a   ; dos vueltas por dibujo
	ld l,a			;497c
	ld h,000h		;497d
	ld bc,05fd8h		;497f   ; dibujos de explosion
	add hl,bc			;4982
	ld a,(hl)			;4983
	ld hl,0000dh		;4984   ; el dibujo
	add hl,de			;4987
	ld (hl),a			;4988
	jp pinta_enemigo		;4989
mueve_segun_especie:
	ld l,e			;498c
	ld h,d			;498d
	push de			;498e
	call mueve_enemigo		;498f   ; avanza, dispara y mira si toca al jugador
	pop hl			;4992
	or a			;4993   ; 0: se ha ido o se ha recogido
	jp nz,pinta_enemigo		;4994   ; sigue en pantalla
	xor a			;4997
	ld (hl),a			;4998
	call quita_sprite_enemigo		;4999   ; fuera de la pantalla, en las dos tablas
	jp enemigo_siguiente		;499c
pinta_enemigo:
	ld hl,(0e30eh)		;499f   ; el enemigo que se mira
	ex de,hl			;49a2
	ld l,e			;49a3
	ld h,d			;49a4
	push de			;49a5
	call pinta_sprite_enemigo		;49a6   ; en las dos tablas de sprites, en orden contrario
	pop hl			;49a9
	ld bc,00006h		;49aa   ; las vueltas que lleva
	add hl,bc			;49ad
	inc (hl)			;49ae   ; una vuelta mas
	jp enemigo_siguiente		;49af
mira_si_sale:
	ld hl,(0e2fch)		;49b2   ; la tanda que saca un enemigo en esta vuelta
	ld a,l			;49b5
	or h			;49b6
	jp z,enemigo_siguiente		;49b7   ; ninguna tanda saca nada
	ld hl,00003h		;49ba   ; el nivel
	add hl,de			;49bd
	ld a,(0e00dh)		;49be   ; la especie que toca sacar
	rlca			;49c1   ; los dos bits altos: el nivel
	rlca			;49c2
	and 003h		;49c3   ; de 0 a 3
	ld (hl),a			;49c5
	ld a,(0e00dh)		;49c6   ; la especie que toca sacar
	and 03fh		;49c9   ; y quita el nivel
	ld (0e00dh),a		;49cb   ; guarda la especie que toca sacar
	cp 012h		;49ce   ; 0x12: las especies 18, 19 y 20
	jp c,enemigo_normal		;49d0   ; las demas
	ld a,004h		;49d3   ; 4: salen de abajo y no se les puede dar hasta que suben
	jp apunta_estado		;49d5
enemigo_normal:
	ld a,001h		;49d8
apunta_estado:
	ld (de),a			;49da
	ld hl,00007h		;49db   ; la x
	add hl,de			;49de
	ld (hl),0f0h		;49df   ; por la derecha
	ld hl,00002h		;49e1   ; la especie
	add hl,de			;49e4
	ld a,(0e00dh)		;49e5   ; la especie que toca sacar
	ld (hl),a			;49e8
	dec a			;49e9
	ld l,a			;49ea
	ld h,000h		;49eb
	add hl,hl			;49ed   ; la ficha de su especie: diez bytes
	ld c,l			;49ee
	ld b,h			;49ef
	add hl,hl			;49f0   ; por 4
	add hl,hl			;49f1
	add hl,bc			;49f2
	ld bc,0b994h		;49f3   ; diez bytes por especie, de la 1 a la 20: y mas alta, entre cuantas, color, como salen, tres cantidades y tres ritmos
	add hl,bc			;49f6
	push hl			;49f7
	inc hl			;49f8
	inc hl			;49f9
	ld a,(hl)			;49fa   ; byte 2 de la ficha: el color
	ld hl,0000bh		;49fb   ; el color
	add hl,de			;49fe
	ld (hl),a			;49ff
	ld hl,(0e2fch)		;4a00   ; la tanda que saca un enemigo en esta vuelta
	inc hl			;4a03
	inc hl			;4a04
	ld a,(hl)			;4a05
	pop hl			;4a06
	cp 002h		;4a07   ; 2: en fila
	jp nz,altura_al_azar		;4a09   ; el primero de la tanda, o los sueltos
	ld hl,(0e2fch)		;4a0c   ; la tanda que saca un enemigo en esta vuelta
	inc hl			;4a0f
	ld a,(hl)			;4a10
	ld hl,00008h		;4a11   ; a la misma altura que el anterior
	add hl,de			;4a14
	ld (hl),a			;4a15
	jp enemigo_listo		;4a16
altura_al_azar:
	push de			;4a19
	push hl			;4a1a
	inc hl			;4a1b
	ld b,(hl)			;4a1c   ; byte 1 de la ficha: entre que alturas
	ld hl,0e39bh		;4a1d   ; la y del jugador
	ld a,(0e396h)		;4a20   ; la cuenta que hace de azar
	inc a			;4a23
	ld (0e396h),a		;4a24   ; guarda la cuenta que hace de azar
	and 03fh		;4a27   ; de 0 a 63, segun el azar
	add a,(hl)			;4a29   ; contando desde la altura del jugador
	call divide		;4a2a   ; el resto de dividir
	pop hl			;4a2d
	ld a,(hl)			;4a2e   ; byte 0 de la ficha: desde donde
	add a,b			;4a2f
	and 0f8h		;4a30   ; a multiplos de ocho
	pop de			;4a32
	ld hl,00008h		;4a33   ; la y
	add hl,de			;4a36
	ld (hl),a			;4a37
	ld hl,(0e2fch)		;4a38   ; la tanda que saca un enemigo en esta vuelta
	inc hl			;4a3b
	inc hl			;4a3c
	ld a,(hl)			;4a3d
	or a			;4a3e   ; 0: cada uno a su altura
	jp z,enemigo_listo		;4a3f   ; nada que guardar
	ld hl,(0e2fch)		;4a42   ; la tanda que saca un enemigo en esta vuelta
	inc hl			;4a45
	inc hl			;4a46
	inc (hl)			;4a47   ; 1: los demas de la tanda, detras de este
	ld hl,00008h		;4a48   ; la y
	add hl,de			;4a4b
	ld a,(hl)			;4a4c
	ld hl,(0e2fch)		;4a4d   ; la tanda que saca un enemigo en esta vuelta
	inc hl			;4a50
	ld (hl),a			;4a51
enemigo_listo:
	ld hl,00006h		;4a52   ; las vueltas que lleva
	add hl,de			;4a55
	xor a			;4a56   ; los datos suyos, a cero
	ld (hl),a			;4a57
	ld hl,00005h		;4a58   ; otro dato suyo
	add hl,de			;4a5b
	ld (hl),a			;4a5c
	ld hl,00004h		;4a5d   ; un dato suyo
	add hl,de			;4a60
	ld (hl),a			;4a61
	ld hl,0000dh		;4a62   ; el dibujo
	add hl,de			;4a65   ; sin dibujo en la primera vuelta
	ld (hl),000h		;4a66
	ld hl,00000h		;4a68   ; la tanda ya ha sacado el suyo
	ld (0e2fch),hl		;4a6b   ; guarda la tanda que saca un enemigo en esta vuelta
enemigo_siguiente:
	pop af			;4a6e
	dec a			;4a6f
	jp nz,mueve_un_enemigo		;4a70   ; el siguiente
	ret			;4a73

; ----------------------------------------------------------------------
; Mueve un enemigo lo que haya decidido su especie, y mira si toca al jugador. Devuelve 0 si hay que quitarlo.
; ----------------------------------------------------------------------
avanza_enemigo:
	push hl			;4a74
	ld bc,00007h		;4a75   ; la x
	add hl,bc			;4a78
	ld a,(0e30ah)		;4a79   ; lo que se mueve en x
	add a,(hl)			;4a7c
	ld (hl),a			;4a7d
	ld e,a			;4a7e
	ld a,e			;4a7f
	pop hl			;4a80
	cp 0f1h		;4a81   ; fuera por un lado
	jp nc,fuera		;4a83   ; se ha salido
	push hl			;4a86
	ld bc,00008h		;4a87   ; la y
	add hl,bc			;4a8a
	ld a,(0e30bh)		;4a8b   ; lo que se mueve en y
	add a,(hl)			;4a8e
	ld (hl),a			;4a8f
	ld c,a			;4a90
	ld a,c			;4a91
	pop hl			;4a92
	cp 089h		;4a93   ; fuera por abajo, o por arriba
	jp c,mira_choque		;4a95   ; sigue dentro
fuera:
	xor a			;4a98
	ret			;4a99
mira_choque:
	ld a,(hl)			;4a9a
	cp 004h		;4a9b   ; los de estado 4 y las explosiones no chocan
	jp nc,enemigo_sigue		;4a9d   ; nada que mirar
	ld a,(0e39ah)		;4aa0   ; la x del jugador
	sub e			;4aa3   ; la distancia en x
	add a,008h		;4aa4   ; para comparar sin signo
	cp 011h		;4aa6   ; ocho puntos a cada lado
	jp nc,enemigo_sigue		;4aa8   ; lejos
	ld a,(0e39bh)		;4aab   ; la y del jugador
	sub c			;4aae   ; la distancia en y
	add a,018h		;4aaf   ; para comparar sin signo
	cp 021h		;4ab1   ; de 24 por encima a 8 por debajo
	jp nc,enemigo_sigue		;4ab3   ; lejos
	ld a,(hl)			;4ab6
	cp 003h		;4ab7   ; 3: es la capsula
	jp nz,jugador_tocado		;4ab9   ; es un enemigo o un disparo
	ld a,(0e2ech)		;4abc   ; la cuenta de derribados con que salio la capsula: 0, vida; si no, bomba
	or a			;4abf   ; la cuenta de derribados cuando salio
	jp nz,capsula_de_bomba		;4ac0   ; es la otra
	ld hl,04000h		;4ac3   ; el efecto de la vida
	ld (0eaf4h),hl		;4ac6   ; guarda los efectos pedidos, uno por bit
	ld a,001h		;4ac9   ; una vida
	call suma_vidas		;4acb   ; A vidas mas (255 quita una)
	jp capsula_recogida		;4ace
capsula_de_bomba:
	call estalla_todo		;4ad1   ; estalla todo lo que hay en pantalla
capsula_recogida:
	xor a			;4ad4   ; 0: fuera la capsula
	ret			;4ad5
jugador_tocado:
	ld a,(0e399h)		;4ad6   ; el estado del jugador
	dec a			;4ad9   ; 1: vivo y vulnerable
	jp z,pierde_el_robot		;4ada   ; vulnerable
	ld a,001h		;4add   ; 1: el enemigo sigue
	ret			;4adf
pierde_el_robot:
	ld a,(0e3a9h)		;4ae0   ; si el jugador es invulnerable (truco)
	or a			;4ae3   ; con el truco no le pasa nada
	jp nz,estalla_el_enemigo		;4ae4   ; el enemigo si estalla
	ld a,003h		;4ae7   ; 3: estalla
	ld (0e399h),a		;4ae9   ; el estado del jugador: 3
estalla_el_enemigo:
	ld a,005h		;4aec   ; y el enemigo tambien
	ld (hl),a			;4aee
	ld bc,00006h		;4aef   ; sus vueltas, desde cero
	add hl,bc			;4af2
	xor a			;4af3
	ld (0e39eh),a		;4af4   ; vueltas que lleva el jugador en ese estado: a cero
	ld (hl),a			;4af7
	ld hl,(0eaf4h)		;4af8   ; los efectos pedidos, uno por bit
	ld a,h			;4afb
	or 010h		;4afc   ; el efecto de la explosion
	ld h,a			;4afe
	ld (0eaf4h),hl		;4aff   ; guarda los efectos pedidos, uno por bit
enemigo_sigue:
	ld a,001h		;4b02
	ret			;4b04
estalla_todo:		; La capsula de bomba: enemigos y disparos
	ld de,0e0efh		;4b05   ; el enemigo 0, menos uno
	ld c,01dh		;4b08   ; los 29
estalla_uno:
	ld hl,0000fh		;4b0a   ; el enemigo siguiente
	add hl,de			;4b0d
	ex de,hl			;4b0e
	ld a,(de)			;4b0f
	or a			;4b10   ; hueco libre
	jp z,estalla_el_siguiente		;4b11
	ld a,005h		;4b14   ; estallando: cada uno dara sus puntos y contara como derribado
	ld (de),a			;4b16
	ld hl,00006h		;4b17   ; las vueltas que lleva
	add hl,de			;4b1a
	ld (hl),000h		;4b1b   ; desde la primera vuelta de la explosion
	ld hl,(0eaf4h)		;4b1d   ; los efectos pedidos, uno por bit
	ld a,h			;4b20
	or 020h		;4b21   ; el efecto de la bomba
	ld h,a			;4b23
	ld (0eaf4h),hl		;4b24   ; guarda los efectos pedidos, uno por bit
estalla_el_siguiente:
	dec c			;4b27
	jp nz,estalla_uno		;4b28   ; el siguiente
	ret			;4b2b

; ----------------------------------------------------------------------
; DATOS dibujos_de_disparo: Los tres disparos enemigos: el que apunta a
;   dieciseis direcciones, el segundo y el tercero
;   0x4b2c..0x4b2f  (3 bytes)
DATA_dibujos_de_disparo:
	defb 024h,01ch,020h	; 4b2c

; ======================================================================
; CODIGO 0x4b2f..0x4ded  (702 bytes)
; ======================================================================


dispara_enemigo:		; Un disparo enemigo en el primer hueco: A la x, E la y; 0xE30C dice cual y hacia donde
	ld (0e310h),a		;4b2f   ; guarda la x del que dispara
	ld hl,0e311h		;4b32   ; la y del que dispara
	ld (hl),e			;4b35
	ld de,0e0efh		;4b36   ; el enemigo 0, menos uno
	ld c,01dh		;4b39   ; el primer hueco de los 29
busca_hueco_enemigo:
	ld hl,0000fh		;4b3b   ; el enemigo siguiente
	add hl,de			;4b3e
	ex de,hl			;4b3f
	ld a,(de)			;4b40
	or a			;4b41
	jp nz,hueco_enemigo_siguiente		;4b42   ; ocupado
	ld a,002h		;4b45   ; 2: disparo enemigo
	ld (de),a			;4b47
	ld a,(0e310h)		;4b48   ; la x del que dispara
	add a,004h		;4b4b   ; cuatro puntos a la derecha
	ld hl,00007h		;4b4d   ; la x
	add hl,de			;4b50
	ld (hl),a			;4b51
	ld hl,00008h		;4b52   ; la y
	add hl,de			;4b55
	ld a,(0e311h)		;4b56   ; la y del que dispara
	ld (hl),a			;4b59
	ld a,(0e30ch)		;4b5a   ; si dispara, y como
	push af			;4b5d
	rlca			;4b5e   ; los dos bits altos: el dibujo
	rlca			;4b5f
	and 003h		;4b60   ; de 0 a 2
	ld l,a			;4b62
	ld h,000h		;4b63
	ld bc,04b2ch		;4b65   ; los tres disparos enemigos: el que apunta a dieciseis direcciones, el segundo y el tercero
	add hl,bc			;4b68
	ld a,(hl)			;4b69
	ld hl,0000dh		;4b6a   ; el dibujo
	add hl,de			;4b6d
	ld (hl),a			;4b6e
	ld hl,00002h		;4b6f   ; la especie
	add hl,de			;4b72
	ld (hl),000h		;4b73   ; la especie 0
	ld hl,0000bh		;4b75   ; el color
	add hl,de			;4b78
	ld (hl),00fh		;4b79   ; blanco
	pop af			;4b7b
	and 03fh		;4b7c   ; los seis bajos: la direccion
	cp 011h		;4b7e   ; 0x11
	jp nc,direccion_al_azar		;4b80   ; de 1 a 16: una fija
	dec a			;4b83   ; de 0 a 15, en el sentido del reloj desde arriba
	jp apunta_direccion		;4b84
direccion_al_azar:
	push af			;4b87
	cp 015h		;4b88   ; 0x15 o mas: cualquiera de las dieciseis
	jp nc,cualquiera		;4b8a   ; sin limite
	ld a,001h		;4b8d   ; si no, una de ocho
	jp saca_azar		;4b8f
cualquiera:
	xor a			;4b92
saca_azar:
	ld b,a			;4b93
	ld a,(0e396h)		;4b94   ; la cuenta que hace de azar
	inc a			;4b97
	ld (0e396h),a		;4b98   ; guarda la cuenta que hace de azar
	and 00fh		;4b9b   ; de 0 a 15
	call divide_a		;4b9d   ; partido por dos si son ocho
	ld b,a			;4ba0
	pop af			;4ba1
	sub 011h		;4ba2   ; y desde donde: 0, 4, 8 o 12
	add a,a			;4ba4   ; por 4
	add a,a			;4ba5
	add a,b			;4ba6
	and 00fh		;4ba7   ; de 0 a 15
apunta_direccion:
	ld hl,00004h		;4ba9   ; un dato suyo
	add hl,de			;4bac
	ld (hl),a			;4bad
	ret			;4bae
hueco_enemigo_siguiente:
	dec c			;4baf
	jp nz,busca_hueco_enemigo		;4bb0   ; el siguiente
	ret			;4bb3

; ----------------------------------------------------------------------
; Un golpe de fuerza C en la casilla A, E: revienta todo lo que haya a 16 puntos. Fuerza 0, enemigos; 1, tambien sus disparos. Devuelve si ha dado.
; ----------------------------------------------------------------------
mira_golpe:
	ld hl,0e314h		;4bb4   ; la fuerza del golpe
	ld (hl),c			;4bb7
	ld hl,0e313h		;4bb8   ; la y del golpe
	ld (hl),e			;4bbb
	ld (0e312h),a		;4bbc   ; guarda la x del golpe
	xor a			;4bbf
	ld (0e315h),a		;4bc0   ; si ha dado en algo: a cero
	ld bc,0e0efh		;4bc3   ; el enemigo 0, menos uno
	ld e,01dh		;4bc6   ; 29
golpe_en_uno:
	ld hl,0000fh		;4bc8   ; el enemigo siguiente
	add hl,bc			;4bcb
	ld c,l			;4bcc
	ld b,h			;4bcd
	ld a,(bc)			;4bce
	dec a			;4bcf   ; el estado, menos 1: libre queda en 255
	ld h,a			;4bd0
	ld a,(0e314h)		;4bd1   ; la fuerza del golpe
	cp h			;4bd4   ; la fuerza contra lo que aguanta
	jp c,golpe_siguiente		;4bd5   ; aguanta: capsulas, los que aun suben, explosiones, y disparos si la fuerza es 0
	ld hl,00007h		;4bd8   ; la x
	add hl,bc			;4bdb
	ld a,(hl)			;4bdc
	ld hl,(0e312h)		;4bdd   ; la x del golpe
	sub l			;4be0
	add a,010h		;4be1   ; la distancia en x
	cp 01dh		;4be3   ; de 16 a la izquierda a 12 a la derecha
	jp nc,golpe_siguiente		;4be5   ; lejos
	ld hl,00008h		;4be8   ; la y
	add hl,bc			;4beb
	ld a,(hl)			;4bec
	ld hl,(0e313h)		;4bed   ; la y del golpe
	sub l			;4bf0
	add a,00ch		;4bf1   ; la distancia en y
	cp 019h		;4bf3   ; doce puntos arriba o abajo
	jp nc,golpe_siguiente		;4bf5   ; lejos
	ld a,005h		;4bf8   ; 5: estallando
	ld (bc),a			;4bfa
	ld (0e315h),a		;4bfb   ; si ha dado en algo: 5
	ld hl,00006h		;4bfe   ; las vueltas que lleva
	add hl,bc			;4c01
	ld (hl),000h		;4c02   ; desde la primera vuelta de la explosion
	ld hl,(0eaf4h)		;4c04   ; los efectos pedidos, uno por bit
	ld a,h			;4c07
	or 010h		;4c08   ; el efecto del golpe
	ld h,a			;4c0a
	ld (0eaf4h),hl		;4c0b   ; guarda los efectos pedidos, uno por bit
golpe_siguiente:
	dec e			;4c0e
	jp nz,golpe_en_uno		;4c0f   ; el siguiente
	ld a,(0e315h)		;4c12   ; si ha dado en algo
	ret			;4c15
vuela_o_entra:		; Mueve al jugador A en x y E en y; devuelve 1 si entra en la base
	ld c,a			;4c16   ; guarda el avance en x
	ld a,(0e006h)		;4c17   ; lo que le queda a la base por cruzar la pantalla, de 32 a 0
	or a			;4c1a   ; mira si es cero
	jp z,avanza_x		;4c1b   ; no hay base cruzando
	ld a,(0e39bh)		;4c1e   ; la y del jugador
	cp 06eh		;4c21   ; 0x6E: casi en el suelo
	jp c,avanza_x		;4c23   ; demasiado alto
	ld a,e			;4c26   ; y bajando
	dec a			;4c27
	and 080h		;4c28   ; el signo
	jp nz,avanza_x		;4c2a   ; sube o esta quieto
	ld hl,(0e009h)		;4c2d   ; donde va la base, en puntos
	push bc			;4c30
	ld a,(0e39ah)		;4c31   ; la x del jugador
	ld c,a			;4c34
	ld b,000h		;4c35
	ld a,c			;4c37
	sub l			;4c38
	ld c,a			;4c39   ; de la base al robot
	ld a,b			;4c3a
	sbc a,h			;4c3b
	ld b,a			;4c3c
	ld hl,0fff8h		;4c3d   ; menos ocho
	add hl,bc			;4c40
	pop bc			;4c41
	ld a,l			;4c42   ; 33 puntos de ancho: la entrada
	sub 021h		;4c43   ; contra 0x21, en 16 bits
	ld a,h			;4c45
	sbc a,000h		;4c46
	jp nc,avanza_x		;4c48   ; no esta sobre la entrada
	ld a,001h		;4c4b   ; dentro
	ret			;4c4d
avanza_x:
	ld a,(0e39ah)		;4c4e   ; la x del jugador
	add a,c			;4c51
	cp 0f1h		;4c52   ; no sale por la derecha, ni por la izquierda
	jp nc,avanza_y		;4c54   ; se saldria: no se mueve en x
	ld (0e39ah),a		;4c57   ; guarda la x del jugador
avanza_y:
	ld a,(0e39bh)		;4c5a   ; la y del jugador
	add a,e			;4c5d
	cp 079h		;4c5e   ; ni por abajo, ni por arriba
	jp nc,sigue_fuera		;4c60   ; se saldria: no se mueve en y
	ld (0e39bh),a		;4c63   ; guarda la y del jugador
sigue_fuera:
	xor a			;4c66
	ret			;4c67

; ----------------------------------------------------------------------
; ===== LA BOMBA Y EL RAYO ANCHO =====
; ----------------------------------------------------------------------
mueve_bomba:		; BALLISTIC BOMB
	ld a,(0e2eeh)		;4c68   ; en que esta el arma grande: 0 nada, 1 en marcha, 2 estallando
	or a			;4c6b   ; ya hay una en marcha
	jp nz,bomba_en_marcha		;4c6c   ; ya va por ahi
	ld a,(0e004h)		;4c6f   ; el boton
	or a			;4c72   ; sin boton no sale
	ret z			;4c73
	ld a,(0e39ah)		;4c74   ; la x del jugador
	cp 0e0h		;4c77   ; demasiado a la derecha
	ret nc			;4c79   ; no cabria
	ld hl,(0eaf4h)		;4c7a   ; los efectos pedidos, uno por bit
	ld a,h			;4c7d
	or 001h		;4c7e   ; su efecto
	ld h,a			;4c80
	ld (0eaf4h),hl		;4c81   ; guarda los efectos pedidos, uno por bit
	ld a,001h		;4c84   ; 1: en marcha
	ld (0e2eeh),a		;4c86   ; en que esta el arma grande: 0 nada, 1 en marcha, 2 estallando: 1
	xor a			;4c89
	ld (0e2edh),a		;4c8a   ; si el arma grande esta pintada: a cero
	ld a,00ch		;4c8d   ; doce vueltas y estalla
	ld (0e2f0h),a		;4c8f   ; lo que avanza el arma grande: 0x0C
	ld a,(0e39ah)		;4c92   ; la x del jugador
	ld (0e2f1h),a		;4c95   ; guarda la x de la bomba
	ld a,(0e39bh)		;4c98   ; la y del jugador
	add a,00ah		;4c9b
	and 0f8h		;4c9d   ; a multiplos de ocho
	ld (0e2f2h),a		;4c9f   ; guarda la y de la bomba
	ret			;4ca2
bomba_en_marcha:
	ld a,(0e2eeh)		;4ca3   ; en que esta el arma grande: 0 nada, 1 en marcha, 2 estallando
	dec a			;4ca6   ; 2: estallando
	jp nz,estallido		;4ca7   ; ya ha estallado
	call borra_bomba		;4caa   ; la borra
	ld a,(0e2f1h)		;4cad   ; la x de la bomba
	add a,008h		;4cb0   ; ocho puntos por vuelta
	ld (0e2f1h),a		;4cb2   ; guarda la x de la bomba
	cp 0f1h		;4cb5   ; se ha ido por la derecha
	jp c,bomba_avanza		;4cb7   ; sigue en pantalla
	xor a			;4cba
	ld (0e2eeh),a		;4cbb   ; en que esta el arma grande: 0 nada, 1 en marcha, 2 estallando: a cero
	ret			;4cbe
bomba_avanza:
	ld a,(0e2f0h)		;4cbf   ; lo que avanza el arma grande
	dec a			;4cc2
	ld (0e2f0h),a		;4cc3   ; guarda lo que avanza el arma grande
	or a			;4cc6
	jp z,bomba_estalla		;4cc7   ; se le ha acabado el tiempo
	ld c,001h		;4cca   ; fuerza 1: rompe disparos
	ld a,(0e2f2h)		;4ccc   ; la y de la bomba
	ld e,a			;4ccf
	ld a,(0e2f1h)		;4cd0   ; la x de la bomba
	call mira_golpe		;4cd3   ; si toca algo, estalla antes
	or a			;4cd6
	jp z,pinta_la_bomba		;4cd7   ; no ha tocado nada
bomba_estalla:
	ld a,(0e2f1h)		;4cda   ; la x de la bomba
	sub 020h		;4cdd   ; el dibujo mide seis caracteres: que quepa
	cp 0b1h		;4cdf   ; 0xD1 de x, como mucho
	jp nc,pinta_la_bomba		;4ce1   ; pegada a un borde, no estalla
	ld hl,(0eaf4h)		;4ce4   ; los efectos pedidos, uno por bit
	ld a,h			;4ce7
	or 020h		;4ce8   ; el efecto del estallido
	ld h,a			;4cea
	ld (0eaf4h),hl		;4ceb   ; guarda los efectos pedidos, uno por bit
	xor a			;4cee
	ld (0e2edh),a		;4cef   ; si el arma grande esta pintada: a cero
	ld (0e2efh),a		;4cf2   ; el paso del arma grande: a cero
	ld a,002h		;4cf5   ; 2: estallando
	ld (0e2eeh),a		;4cf7   ; en que esta el arma grande: 0 nada, 1 en marcha, 2 estallando: 2
	ret			;4cfa
pinta_la_bomba:
	call pinta_bomba		;4cfb   ; dos por dos caracteres, desde el 0x50
	ret			;4cfe
estallido:
	ld a,(0e2efh)		;4cff   ; seis vueltas
	cp 002h		;4d02   ; las dos primeras
	jp c,estallido_rojo		;4d04   ; el resto, en rojo
	ld hl,000a0h		;4d07   ; amarillo
	jp golpes_del_estallido		;4d0a
estallido_rojo:
	ld hl,00060h		;4d0d   ; rojo oscuro
golpes_del_estallido:
	ld a,l			;4d10
	ld (0e2f5h),a		;4d11   ; guarda el color del estallido
	ld a,(0e2efh)		;4d14   ; el paso del arma grande
	cp 003h		;4d17   ; en las tres primeras vueltas pega cinco veces
	jp nc,repinta_estallido		;4d19   ; ya no pega
	ld c,001h		;4d1c   ; en el centro
	ld a,(0e2f2h)		;4d1e   ; la y de la bomba
	ld e,a			;4d21
	ld a,(0e2f1h)		;4d22   ; la x de la bomba
	call mira_golpe		;4d25   ; fuerza 1
	ld c,001h		;4d28   ; fuerza 1
	ld a,(0e2f2h)		;4d2a   ; la y de la bomba
	add a,018h		;4d2d   ; 24 puntos por debajo
	ld e,a			;4d2f
	ld a,(0e2f1h)		;4d30   ; la x de la bomba
	call mira_golpe		;4d33   ; el segundo golpe
	ld c,001h		;4d36
	ld a,(0e2f2h)		;4d38   ; la y de la bomba
	sub 018h		;4d3b   ; 24 por encima
	ld e,a			;4d3d
	ld a,(0e2f1h)		;4d3e   ; la x de la bomba
	call mira_golpe		;4d41   ; el tercero
	ld c,001h		;4d44
	ld a,(0e2f2h)		;4d46   ; la y de la bomba
	ld e,a			;4d49
	ld a,(0e2f1h)		;4d4a   ; la x de la bomba
	add a,018h		;4d4d   ; 24 a la derecha
	call mira_golpe		;4d4f   ; el cuarto
	ld c,001h		;4d52
	ld a,(0e2f2h)		;4d54   ; la y de la bomba
	ld e,a			;4d57
	ld a,(0e2f1h)		;4d58   ; la x de la bomba
	sub 018h		;4d5b   ; y 24 a la izquierda
	call mira_golpe		;4d5d   ; y el quinto
repinta_estallido:
	call borra_estallido		;4d60   ; lo borra
	ld hl,0e2efh		;4d63   ; el paso del arma grande
	inc (hl)			;4d66   ; uno mas
	ld a,(hl)			;4d67
	dec a			;4d68
	cp 006h		;4d69   ; la ultima
	jp nc,estallido_acabado		;4d6b   ; la ultima vuelta: no lo pinta
	call pinta_estallido		;4d6e   ; lo pinta
	ret			;4d71
estallido_acabado:
	xor a			;4d72
	ld (0e2eeh),a		;4d73   ; en que esta el arma grande: 0 nada, 1 en marcha, 2 estallando: a cero
	ret			;4d76
mueve_rayo_ancho:		; WIDE BEAM: se abre y se cierra delante del robot mientras se aprieta el boton
	ld a,(0e004h)		;4d77   ; el boton
	or a			;4d7a   ; mira si es cero
	jp z,apaga_rayo		;4d7b   ; sin boton, se apaga
	ld a,(0e2eeh)		;4d7e   ; en que esta el arma grande: 0 nada, 1 en marcha, 2 estallando
	or a			;4d81   ; mira si es cero
	jp nz,rayo_abierto		;4d82   ; ya esta abierto
	ld hl,(0eaf4h)		;4d85   ; los efectos pedidos, uno por bit
	ld a,l			;4d88   ; su efecto
	or 080h		;4d89
	ld l,a			;4d8b
	ld (0eaf4h),hl		;4d8c   ; guarda los efectos pedidos, uno por bit
	ld a,002h		;4d8f   ; empieza a medio abrir
	ld (0e2efh),a		;4d91   ; el paso del arma grande: 2
	ld a,001h		;4d94   ; y abriendose
	ld (0e2f0h),a		;4d96   ; lo que avanza el arma grande: 1
	ld (0e2eeh),a		;4d99   ; en que esta el arma grande: 0 nada, 1 en marcha, 2 estallando: 1
	xor a			;4d9c
	ld (0e2edh),a		;4d9d   ; si el arma grande esta pintada: a cero
rayo_abierto:
	ld a,(0e2efh)		;4da0   ; el paso del arma grande
	and 001h		;4da3   ; una vuelta de cada dos
	jp nz,mira_extremos		;4da5   ; en las impares no se repinta
	call borra_rayo		;4da8   ; borra el anterior
	ld a,(0e2efh)		;4dab   ; el paso del arma grande
	rrca			;4dae   ; la mitad
	and 07fh		;4daf   ; la mitad: de 0 a 6
	call pinta_rayo		;4db1   ; y pinta el nuevo
mira_extremos:
	ld a,(0e2efh)		;4db4   ; el paso del arma grande
	or a			;4db7   ; mira si es cero
	jp z,cambia_de_sentido		;4db8   ; del todo cerrado
	ld a,(0e2efh)		;4dbb   ; el paso del arma grande
	cp 00dh		;4dbe   ; 13: del todo hacia abajo
	jp nz,paso_del_rayo		;4dc0   ; a medio camino
cambia_de_sentido:
	ld hl,(0eaf4h)		;4dc3   ; los efectos pedidos, uno por bit
	ld a,l			;4dc6   ; el efecto, en cada extremo
	or 080h		;4dc7
	ld l,a			;4dc9
	ld (0eaf4h),hl		;4dca   ; guarda los efectos pedidos, uno por bit
	ld a,(0e2f0h)		;4dcd   ; lo que avanza el arma grande
	cpl			;4dd0   ; cambia el signo
	inc a			;4dd1
	ld (0e2f0h),a		;4dd2   ; guarda lo que avanza el arma grande
paso_del_rayo:
	ld hl,0e2f0h		;4dd5   ; lo que avanza el arma grande
	ld a,(0e2efh)		;4dd8   ; el paso del arma grande
	add a,(hl)			;4ddb
	ld (0e2efh),a		;4ddc   ; guarda el paso del arma grande
	ret			;4ddf
apaga_rayo:
	ld a,(0e2eeh)		;4de0   ; en que esta el arma grande: 0 nada, 1 en marcha, 2 estallando
	or a			;4de3   ; mira si es cero
	ret z			;4de4   ; no habia rayo
	call borra_rayo		;4de5   ; borra lo que quede
	xor a			;4de8
	ld (0e2eeh),a		;4de9   ; en que esta el arma grande: 0 nada, 1 en marcha, 2 estallando: a cero
	ret			;4dec

; ----------------------------------------------------------------------
; DATOS casillas_del_rayo: Los caracteres de cada forma del rayo ancho, cuatro
;   por forma
;   0x4ded..0x4e09  (28 bytes)
DATA_casillas_del_rayo:
	defb 040h,040h,040h,040h	; 4ded
	defb 041h,042h,041h,042h	; 4df1
	defb 043h,044h,045h,046h	; 4df5
	defb 047h,047h,047h,047h	; 4df9
	defb 04ch,04fh,04eh,049h	; 4dfd
	defb 048h,04bh,048h,04bh	; 4e01
	defb 04ah,04ah,04ah,04ah	; 4e05

; ----------------------------------------------------------------------
; DATOS mascaras_del_rayo: Cuantas casillas por fila, menos una
;   0x4e09..0x4e10  (7 bytes)
DATA_mascaras_del_rayo:
	defb 000h,001h,003h,0ffh,003h,001h,000h	; 4e09

; ----------------------------------------------------------------------
; DATOS tamanos_del_rayo: Cuantas casillas en total
;   0x4e10..0x4e17  (7 bytes)
DATA_tamanos_del_rayo:
	defb 008h,00bh,00ch,00ch,00ch,00bh,008h	; 4e10

; ======================================================================
; CODIGO 0x4e17..0x4fdd  (454 bytes)
; ======================================================================


pinta_rayo:		; La forma A del rayo ancho, y golpea en cada casilla
	ld e,a			;4e17
	ld hl,0e38eh		;4e18   ; la forma del rayo ancho
	ld (hl),e			;4e1b
	ld a,(0e39ah)		;4e1c   ; la x del jugador
	add a,00fh		;4e1f   ; a la derecha del robot, a multiplos de ocho
	and 0f8h		;4e21   ; a multiplos de ocho
	ld (0e391h),a		;4e23   ; guarda la x del rayo
	ld a,e			;4e26   ; las formas 4 en adelante van hacia abajo
	and 004h		;4e27   ; de la mitad para abajo
	add a,a			;4e29
	ld l,a			;4e2a
	ld a,(0e39bh)		;4e2b   ; la y del jugador
	add a,l			;4e2e
	add a,00ah		;4e2f   ; a la altura del canon
	ld (0e392h),a		;4e31   ; guarda la y del rayo
	ld a,l			;4e34
	add a,a			;4e35   ; cada fila, ocho mas arriba o mas abajo
	sub 008h		;4e36   ; ocho arriba en unas y ocho abajo en otras
	ld (0e38fh),a		;4e38   ; guarda lo que baja cada fila del rayo
	ld l,e			;4e3b
	ld h,000h		;4e3c
	ld bc,04e09h		;4e3e   ; cuantas casillas por fila, menos una
	add hl,bc			;4e41
	ld a,(hl)			;4e42   ; cuantas casillas por fila
	push af			;4e43
	ld l,e			;4e44
	ld h,000h		;4e45
	ld bc,04e10h		;4e47   ; cuantas casillas en total
	add hl,bc			;4e4a
	ld e,(hl)			;4e4b   ; cuantas en total
	ld hl,0e316h		;4e4c   ; la lista de casillas del rayo ancho
	ld (0e394h),hl		;4e4f   ; guarda donde se apunta la casilla del rayo
	xor a			;4e52
	ld (0e390h),a		;4e53   ; la casilla del rayo que toca: a cero
	pop bc			;4e56
	ld c,b			;4e57
pinta_casilla_del_rayo:
	cp e			;4e58   ; ya estan todas
	jp nc,rayo_pintado		;4e59
	ld hl,(0e391h)		;4e5c   ; la x del rayo
	ld a,l			;4e5f
	cp 0f1h		;4e60   ; se sale por la derecha
	jp nc,rayo_pintado		;4e62
	ld a,(0e392h)		;4e65   ; la y del rayo
	cp 089h		;4e68   ; o por abajo
	jp nc,rayo_pintado		;4e6a
	push af			;4e6d
	ld a,c			;4e6e
	ld (0e393h),a		;4e6f   ; guarda la mascara de fin de fila del rayo
	pop af			;4e72
	push de			;4e73
	ld e,a			;4e74
	ld (0e392h),a		;4e75   ; guarda la y del rayo
	ld a,l			;4e78
	ld c,000h		;4e79   ; fuerza 0 en la casilla...
	push af			;4e7b
	ld a,l			;4e7c
	ld (0e391h),a		;4e7d   ; guarda la x del rayo
	pop af			;4e80
	call mira_golpe		;4e81   ; ...y el golpe llega a dieciseis puntos
	ld a,(0e390h)		;4e84   ; la casilla del rayo que toca
	push af			;4e87
	ld hl,0e392h		;4e88   ; la y del rayo
	ld e,(hl)			;4e8b
	ld hl,0e392h		;4e8c   ; la y del rayo
	ld (hl),e			;4e8f
	ld hl,(0e391h)		;4e90   ; la x del rayo
	ld h,l			;4e93
	push hl			;4e94
	or a			;4e95   ; la primera casilla golpea, pero no se pinta
	jp z,casilla_siguiente		;4e96
	push af			;4e99
	ld a,l			;4e9a
	ld (0e391h),a		;4e9b   ; guarda la x del rayo
	pop af			;4e9e
	ld hl,0e392h		;4e9f   ; la y del rayo
	ld (hl),e			;4ea2
	and 003h		;4ea3   ; de cuatro en cuatro
	ld c,a			;4ea5
	ld b,000h		;4ea6
	ld hl,(0e38eh)		;4ea8   ; la forma del rayo ancho
	ld h,000h		;4eab
	add hl,hl			;4ead   ; por 4
	add hl,hl			;4eae
	add hl,bc			;4eaf
	ld bc,04dedh		;4eb0   ; los caracteres de cada forma del rayo ancho, cuatro por forma
	add hl,bc			;4eb3
	ld a,(hl)			;4eb4   ; el caracter
	ld hl,(0e394h)		;4eb5   ; donde se apunta la casilla del rayo
	ex de,hl			;4eb8
	ld hl,00002h		;4eb9   ; lo apunta para borrarlo despues
	add hl,de			;4ebc
	ld (hl),a			;4ebd
	ld c,a			;4ebe
	push de			;4ebf
	push bc			;4ec0
	ld hl,00001h		;4ec1
	add hl,de			;4ec4
	ld c,e			;4ec5
	ld b,d			;4ec6
	ld a,(0e392h)		;4ec7   ; la y del rayo
	ld e,a			;4eca
	ld (hl),e			;4ecb
	ld hl,(0e391h)		;4ecc   ; la x del rayo
	ld a,l			;4ecf
	ld (bc),a			;4ed0
	pop bc			;4ed1
	call pinta_caracter		;4ed2   ; y lo pinta
	pop bc			;4ed5
	inc bc			;4ed6
	inc bc			;4ed7
	inc bc			;4ed8
	ld l,c			;4ed9
	ld h,b			;4eda
	ld (0e394h),hl		;4edb   ; guarda donde se apunta la casilla del rayo
casilla_siguiente:
	pop af			;4ede
	add a,008h		;4edf   ; ocho puntos a la derecha
	ld (0e391h),a		;4ee1   ; guarda la x del rayo
	pop af			;4ee4
	inc a			;4ee5
	ld (0e390h),a		;4ee6   ; guarda la casilla del rayo que toca
	push af			;4ee9
	ld hl,0e393h		;4eea   ; la mascara de fin de fila del rayo
	ld c,(hl)			;4eed
	and c			;4eee   ; fin de la fila
	ld hl,0e392h		;4eef   ; la y del rayo
	ld e,(hl)			;4ef2
	or a			;4ef3
	jp nz,misma_fila		;4ef4   ; sigue en la misma fila
	ld a,e			;4ef7
	ld hl,(0e38fh)		;4ef8   ; lo que baja cada fila del rayo
	add a,l			;4efb
	ld (0e392h),a		;4efc   ; guarda la y del rayo
misma_fila:
	pop af			;4eff
	pop de			;4f00
	jp pinta_casilla_del_rayo		;4f01   ; y otra vuelta
rayo_pintado:
	ld a,0ffh		;4f04   ; 255 cierra la lista
	ld hl,(0e394h)		;4f06   ; donde se apunta la casilla del rayo
	ld (hl),a			;4f09
	ld a,001h		;4f0a   ; hay rayo que borrar
	ld (0e2edh),a		;4f0c   ; si el arma grande esta pintada: 1
	ret			;4f0f
borra_rayo:
	ld a,(0e2edh)		;4f10   ; si el arma grande esta pintada
	or a			;4f13   ; no hay nada pintado
	ret z			;4f14   ; nada que hacer
	ld bc,0e316h		;4f15   ; la lista de casillas del rayo ancho
borra_casilla_del_rayo:
	ld a,(bc)			;4f18
	inc a			;4f19   ; hasta el 255
	ret z			;4f1a   ; fin de la lista
	ld hl,00001h		;4f1b
	add hl,bc			;4f1e
	ld e,(hl)			;4f1f
	ld a,(bc)			;4f20
	push bc			;4f21
	call devuelve_fondo		;4f22   ; devuelve el fondo que habia
	pop bc			;4f25
	inc bc			;4f26
	inc bc			;4f27
	inc bc			;4f28
	jp borra_casilla_del_rayo		;4f29   ; y otra vuelta

; ----------------------------------------------------------------------
; ===== OBJETOS, PUNTOS Y VIDAS =====
; ----------------------------------------------------------------------
coge_objeto:		; El objeto A
	push af			;4f2c
	cp 003h		;4f2d   ; 3
	jp nc,rayos_o_mejora		;4f2f   ; 0 a 2: arma principal
	ld hl,(0e3aah)		;4f32   ; los diez objetos, uno por bit
	push af			;4f35
	ld a,l			;4f36
	and 0f8h		;4f37   ; quita la que hubiera
	ld l,a			;4f39
	ld (0e3aah),hl		;4f3a   ; guarda los diez objetos, uno por bit
	pop af			;4f3d
	inc a			;4f3e   ; 1 a 3
	ld (0e3b6h),a		;4f3f   ; guarda el arma principal: 0 la de serie, 1 H.S. CANNON, 2 WIDE BEAM, 3 BALLISTIC BOMB
	jp apunta_objeto		;4f42
rayos_o_mejora:
	cp 006h		;4f45   ; 6
	jp nc,mira_hyper_jet		;4f47   ; 3 a 5: rayos auxiliares
	ld hl,(0e3aah)		;4f4a   ; los diez objetos, uno por bit
	push af			;4f4d
	ld a,l			;4f4e
	and 0c7h		;4f4f   ; quita los que hubiera
	ld l,a			;4f51
	ld (0e3aah),hl		;4f52   ; guarda los diez objetos, uno por bit
	pop af			;4f55
	dec a			;4f56
	dec a			;4f57   ; 1 a 3
	ld (0e3b7h),a		;4f58   ; guarda los rayos auxiliares: 0 ninguno, 1 dos, 2 cinco, 3 siete
	jp apunta_objeto		;4f5b
mira_hyper_jet:
	cp 006h		;4f5e   ; 6
	jp nz,mira_accelerator		;4f60
	ld a,001h		;4f63   ; no se quita ni se dobla: ya esta o no esta
	ld (0e3b5h),a		;4f65   ; HYPER JET: el doble de velocidad: 1
	jp apunta_objeto		;4f68
mira_accelerator:
	cp 007h		;4f6b   ; 7
	jp nz,mira_solid_body		;4f6d
	ld a,001h		;4f70
	ld (0e3afh),a		;4f72   ; ACCELERATOR: golpes mas rapidos: 1
	jp apunta_objeto		;4f75
mira_solid_body:
	cp 008h		;4f78   ; 8
	jp nz,pon_super_gear		;4f7a
	ld a,001h		;4f7d
	ld (0e3b1h),a		;4f7f   ; SOLID BODY: la mitad de dano: 1
	jp apunta_objeto		;4f82
pon_super_gear:
	ld a,001h		;4f85
	ld (0e3b0h),a		;4f87   ; SUPER GEAR: el doble de dano: 1
apunta_objeto:
	ld hl,(0e3aah)		;4f8a   ; los diez objetos, uno por bit
	ex de,hl			;4f8d
	pop af			;4f8e
	ld b,a			;4f8f   ; su bit
	ld hl,00001h		;4f90
	call dobla_hl		;4f93   ; HL por dos, B veces
	ld a,e			;4f96
	or l			;4f97
	ld l,a			;4f98
	ld a,d			;4f99
	or h			;4f9a
	ld h,a			;4f9b
	ld (0e3aah),hl		;4f9c   ; guarda los diez objetos, uno por bit
	ret			;4f9f
partida_nueva:
	xor a			;4fa0
	ld (0e3b2h),a		;4fa1   ; el nivel del contrario: a cero
	ld (0e3b3h),a		;4fa4   ; la clase de contrario: a cero
	ld (0e3a9h),a		;4fa7   ; si el jugador es invulnerable (truco): a cero
	ld l,a			;4faa
	ld h,000h		;4fab
	ld (0e3a3h),hl		;4fad   ; guarda los puntos, en centenas
	ld a,l			;4fb0
	ld (0e3a0h),a		;4fb1   ; guarda si es la base final
	ld hl,001f4h		;4fb4   ; 500: la primera vida, a los 50.000 puntos
	ld (0e3a7h),hl		;4fb7   ; guarda los puntos de la proxima vida
	ld a,003h		;4fba   ; tres vidas de reserva
	ld (0e3a2h),a		;4fbc   ; las vidas de reserva: 3
	call sin_objetos		;4fbf   ; fuera los diez
	ret			;4fc2
sin_objetos:		; Fuera los diez
	xor a			;4fc3
	ld (0e3afh),a		;4fc4   ; ACCELERATOR: golpes mas rapidos: a cero
	ld (0e3b0h),a		;4fc7   ; SUPER GEAR: el doble de dano: a cero
	ld (0e3b1h),a		;4fca   ; SOLID BODY: la mitad de dano: a cero
	ld (0e3b7h),a		;4fcd   ; los rayos auxiliares: 0 ninguno, 1 dos, 2 cinco, 3 siete: a cero
	ld (0e3b6h),a		;4fd0   ; el arma principal: 0 la de serie, 1 H.S. CANNON, 2 WIDE BEAM, 3 BALLISTIC BOMB: a cero
	ld (0e3b5h),a		;4fd3   ; HYPER JET: el doble de velocidad: a cero
	ld l,a			;4fd6
	ld h,000h		;4fd7
	ld (0e3aah),hl		;4fd9   ; guarda los diez objetos, uno por bit
	ret			;4fdc

; ----------------------------------------------------------------------
; DATOS txt_ronda_y_puntos: "ROUND  SCORE", "UP" y "00"
;   0x4fdd..0x4ff0  (19 bytes)
DATA_txt_ronda_y_puntos:
	defb 052h,04fh,055h,04eh,044h,020h,020h,053h,043h,04fh,052h,045h,000h	; 4fdd  ROUND  SCORE.
	defb 055h,050h,000h	; 4fea
	defb 030h,030h,000h	; 4fed

; ======================================================================
; CODIGO 0x4ff0..0x512b  (315 bytes)
; ======================================================================


pinta_ronda_y_puntos:
	ld c,0f1h		;4ff0   ; blanco
	push bc			;4ff2
	ld c,016h		;4ff3   ; fila 22, columna 18
	ld e,012h		;4ff5   ; desde la columna 18
	ld hl,04fddh		;4ff7   ; "ROUND  SCORE"
	call escribe_texto		;4ffa   ; el texto HL en la columna E, fila C, del color de la pila
	pop bc			;4ffd
	ld c,081h		;4ffe   ; rojo
	push bc			;5000
	ld c,016h		;5001   ; en la fila de abajo
	push bc			;5003
	ld c,017h		;5004
	ld e,001h		;5006   ; una cifra
	ld a,(0e3a1h)		;5008   ; la ronda, desde 0
	inc a			;500b   ; se escribe desde 1
	ld l,a			;500c
	ld h,000h		;500d
	call escribe_numero		;500f   ; y se vera en la columna 19
	pop bc			;5012
	pop bc			;5013
	ld c,0f1h		;5014   ; "UP"
	push bc			;5016
	ld c,017h		;5017
	ld e,015h		;5019   ; columna 21
	ld hl,04feah		;501b   ; "UP"
	call escribe_texto		;501e   ; el texto HL en la columna E, fila C, del color de la pila
	pop bc			;5021
	ld c,081h		;5022   ; los dos ceros
	push bc			;5024
	ld c,017h		;5025
	ld e,01dh		;5027   ; columna 29
	ld hl,04fedh		;5029   ; "00"
	call escribe_texto		;502c   ; el texto HL en la columna E, fila C, del color de la pila
	pop bc			;502f
	xor a			;5030   ; suma cero vidas: solo las pinta
	call suma_vidas		;5031   ; A vidas mas (255 quita una)
	ld hl,00000h		;5034   ; y cero puntos
	call suma_puntos		;5037   ; HL, en centenas
	ret			;503a

; ----------------------------------------------------------------------
; La pausa y las combinaciones de teclas que no salen en ningun sitio. Devuelve la fila 6 del teclado (SHIFT, CTRL, GRAPH, CAPS, CODE, F1, F2, F3)
; ----------------------------------------------------------------------
teclas_escondidas:
	call ultima_tecla		;503b   ; vacia el almacen del teclado y se queda con la ultima tecla
	cp 01bh		;503e   ; ESC
	jp nz,mira_fila_6		;5040   ; no es ESC
en_pausa:
	call ultima_tecla		;5043   ; hasta que se pulse cualquier tecla
	or a			;5046
	jp z,en_pausa		;5047   ; sigue en pausa
mira_fila_6:
	ld a,006h		;504a   ; la fila 6
	call lee_fila		;504c   ; la fila A del teclado
	push af			;504f
	cp 0cfh		;5050   ; CODE y F1
	jp nz,mira_caps_f3		;5052   ; no son esas
	ld a,001h		;5055   ; una vida mas, en cada vuelta que se mantenga
	call suma_vidas		;5057   ; A vidas mas (255 quita una)
	jp teclas_miradas		;505a
mira_caps_f3:
	cp 077h		;505d   ; CAPS y F3
	jp nz,mira_shift_f2		;505f   ; no son esas
	ld a,(0e3a9h)		;5062   ; si el jugador es invulnerable (truco)
	xor 001h		;5065   ; invulnerable, o deja de serlo
	ld (0e3a9h),a		;5067   ; guarda si el jugador es invulnerable (truco)
	jp teclas_miradas		;506a
mira_shift_f2:
	cp 0beh		;506d   ; SHIFT y F2
	jp nz,mira_shift_graph_f3		;506f   ; no son esas
	ld a,(0e3afh)		;5072   ; ACCELERATOR, SUPER GEAR y SOLID BODY, del reves los tres
	xor 001h		;5075   ; cambia uno...
	ld (0e3afh),a		;5077   ; guarda ACCELERATOR: golpes mas rapidos
	ld a,(0e3b0h)		;507a   ; SUPER GEAR: el doble de dano
	xor 001h		;507d   ; ...otro...
	ld (0e3b0h),a		;507f   ; guarda SUPER GEAR: el doble de dano
	ld a,(0e3b1h)		;5082   ; SOLID BODY: la mitad de dano
	xor 001h		;5085   ; ...y el tercero
	ld (0e3b1h),a		;5087   ; guarda SOLID BODY: la mitad de dano
	jp teclas_miradas		;508a
mira_shift_graph_f3:
	cp 07ah		;508d   ; SHIFT, GRAPH y F3
	jp nz,mira_shift_f3		;508f   ; no son esas
	ld a,(0e3b6h)		;5092   ; el arma principal: 0 la de serie, 1 H.S. CANNON, 2 WIDE BEAM, 3 BALLISTIC BOMB
	inc a			;5095   ; el arma principal siguiente
	ld (0e3b6h),a		;5096   ; guarda el arma principal: 0 la de serie, 1 H.S. CANNON, 2 WIDE BEAM, 3 BALLISTIC BOMB
	cp 004h		;5099   ; cuatro
	jp c,teclas_miradas		;509b   ; todavia hay mas armas
	xor a			;509e
	ld (0e3b6h),a		;509f   ; el arma principal: 0 la de serie, 1 H.S. CANNON, 2 WIDE BEAM, 3 BALLISTIC BOMB: a cero
	jp teclas_miradas		;50a2
mira_shift_f3:
	cp 07eh		;50a5   ; SHIFT y F3
	jp nz,teclas_miradas		;50a7   ; no son esas
	ld a,(0e3b7h)		;50aa   ; los rayos auxiliares: 0 ninguno, 1 dos, 2 cinco, 3 siete
	inc a			;50ad   ; los rayos auxiliares siguientes
	ld (0e3b7h),a		;50ae   ; guarda los rayos auxiliares: 0 ninguno, 1 dos, 2 cinco, 3 siete
	cp 004h		;50b1   ; cuatro
	jp c,teclas_miradas		;50b3   ; todavia hay mas rayos
	xor a			;50b6
	ld (0e3b7h),a		;50b7   ; los rayos auxiliares: 0 ninguno, 1 dos, 2 cinco, 3 siete: a cero
teclas_miradas:
	pop af			;50ba
	ret			;50bb
suma_puntos:		; HL, en centenas; y da la vida que toque
	ex de,hl			;50bc
	ld hl,(0e3a3h)		;50bd   ; los puntos, en centenas
	add hl,de			;50c0   ; al marcador
	ld (0e3a3h),hl		;50c1   ; guarda los puntos, en centenas
	ex de,hl			;50c4
	ld hl,(0e3a7h)		;50c5   ; los puntos de la proxima vida
	ld a,e			;50c8   ; contra la proxima vida
	sub l			;50c9   ; la resta de 16 bits, para comparar
	ld a,d			;50ca
	sbc a,h			;50cb
	jp c,pinta_puntos		;50cc   ; no llega
	ld a,001h		;50cf   ; una vida
	call suma_vidas		;50d1   ; A vidas mas (255 quita una)
	ld hl,(0e3a7h)		;50d4   ; los puntos de la proxima vida
	ld bc,001f4h		;50d7   ; la siguiente, 50.000 puntos despues
	add hl,bc			;50da
	ld (0e3a7h),hl		;50db   ; guarda los puntos de la proxima vida
pinta_puntos:
	ld c,081h		;50de   ; rojo
	push bc			;50e0
	ld c,017h		;50e1
	push bc			;50e3
	ld c,018h		;50e4   ; cinco cifras, columna 24
	ld e,005h		;50e6
	ld hl,(0e3a3h)		;50e8   ; los puntos, en centenas
	call escribe_numero		;50eb   ; HL en decimal, con E cifras y ceros delante
	pop bc			;50ee
	pop bc			;50ef
	ret			;50f0
suma_vidas:		; A vidas mas (255 quita una). Devuelve 0 si no quedaban
	ld l,a			;50f1
	ld a,(0e3a2h)		;50f2   ; las vidas de reserva
	add a,l			;50f5
	ld (0e3b8h),a		;50f6   ; guarda las vidas que quedarian
	and 080h		;50f9   ; por debajo de cero
	jp z,hay_vidas		;50fb   ; quedan
	xor a			;50fe   ; no quedaban
	ret			;50ff
hay_vidas:
	ld a,(0e3b8h)		;5100   ; las vidas que quedarian
	cp 064h		;5103   ; cien: el tope es 99
	jp nc,vidas_hechas		;5105   ; se queda en 99
	ld c,081h		;5108   ; rojo
	push bc			;510a
	ld c,017h		;510b   ; fila 23
	push bc			;510d
	ld (0e3a2h),a		;510e   ; guarda las vidas de reserva
	ld l,a			;5111
	ld h,000h		;5112
	ld e,002h		;5114   ; dos cifras
	ld c,013h		;5116   ; columna 19
	call escribe_numero		;5118   ; HL en decimal, con E cifras y ceros delante
	pop bc			;511b
	pop bc			;511c
vidas_hechas:
	ld a,001h		;511d   ; si quedaban
	ret			;511f
retardo:		; A vueltas de 256
	ld l,a			;5120
retardo_largo:
	xor a			;5121
retardo_corto:
	dec a			;5122
	jp nz,retardo_corto		;5123   ; 256 vueltas
	dec l			;5126
	jp nz,retardo_largo		;5127   ; y A veces
	ret			;512a

; ----------------------------------------------------------------------
; DATOS txt_siglas_punteros: Donde esta la sigla de cada objeto
;   0x512b..0x513f  (20 bytes)
DATA_txt_siglas_punteros:
	defw 0513fh,05142h,05145h,05148h,0514bh,0514eh,05151h,05154h,05157h,0515ah	; 512b

; ----------------------------------------------------------------------
; DATOS txt_siglas: Las siglas del marcador, dos letras cada una
;   0x513f..0x515d  (30 bytes)
DATA_txt_siglas:
	defb 048h,043h,000h	; 513f
	defb 057h,042h,000h	; 5142
	defb 042h,042h,000h	; 5145
	defb 032h,044h,000h	; 5148
	defb 035h,044h,000h	; 514b
	defb 037h,044h,000h	; 514e
	defb 048h,04ah,000h	; 5151
	defb 041h,043h,000h	; 5154
	defb 053h,042h,000h	; 5157
	defb 053h,047h,000h	; 515a

; ----------------------------------------------------------------------
; DATOS txt_items: Las dos filas del rotulo de los objetos
;   0x515d..0x517f  (34 bytes)
DATA_txt_items:
	defb 020h,049h,054h,045h,04dh,053h,020h,020h,020h,020h,02fh,020h,020h,02fh,020h,020h,000h	; 515d   ITEMS    /  /  .
	defb 020h,020h,020h,020h,020h,020h,020h,020h,020h,020h,02fh,020h,020h,02fh,020h,020h,000h	; 516e            /  /  .

; ======================================================================
; CODIGO 0x517f..0x51f2  (115 bytes)
; ======================================================================


pinta_objetos:		; Las siglas de los que se llevan, seis como mucho
	ld c,0f1h		;517f   ; blanco
	push bc			;5181
	ld c,016h		;5182   ; fila 22: " ITEMS"
	ld e,001h		;5184
	ld hl,0515dh		;5186   ; las dos filas del rotulo de los objetos
	call escribe_texto		;5189   ; el texto HL en la columna E, fila C, del color de la pila
	pop bc			;518c
	ld c,0f1h		;518d
	push bc			;518f
	ld c,017h		;5190   ; fila 23
	ld e,001h		;5192   ; desde la columna 1
	ld hl,0516eh		;5194   ; la fila de abajo, vacia
	call escribe_texto		;5197   ; el texto HL en la columna E, fila C, del color de la pila
	pop bc			;519a
	xor a			;519b   ; E cuenta los pintados
	ld e,a			;519c
mira_objeto:
	cp 00ah		;519d   ; diez
	ret nc			;519f
	ld b,a			;51a0
	ld hl,(0e3aah)		;51a1   ; los diez objetos, uno por bit
	push af			;51a4
	call divide_por_dos		;51a5   ; corre los bits
	ld a,l			;51a8   ; si se lleva
	and 001h		;51a9   ; el bit del objeto
	pop hl			;51ab
	ld l,h			;51ac
	ld h,l			;51ad
	push hl			;51ae
	or a			;51af
	jp z,objeto_siguiente		;51b0   ; no lo lleva
	ld a,l			;51b3
	ld (0e3b9h),a		;51b4   ; guarda el objeto que se escribe
	ld c,021h		;51b7   ; verde
	push de			;51b9
	push bc			;51ba
	ld a,e			;51bb
	ld b,003h		;51bc
	ld d,e			;51be
	push de			;51bf
	call divide		;51c0   ; el resto de dividir por tres: su columna
	ld a,b			;51c3
	ld b,a			;51c4   ; tres columnas por sigla
	add a,a			;51c5
	add a,b			;51c6
	add a,009h		;51c7   ; desde la 9
	ld e,a			;51c9
	ld hl,(0e3b9h)		;51ca   ; el objeto que se escribe
	ld h,000h		;51cd
	add hl,hl			;51cf   ; dos bytes por direccion
	ld bc,0512bh		;51d0   ; su sigla
	add hl,bc			;51d3
	ld a,(hl)			;51d4
	inc hl			;51d5
	ld h,(hl)			;51d6
	ld l,a			;51d7
	pop af			;51d8   ; cuantos van ya
	cp 003h		;51d9
	jp c,fila_de_arriba		;51db   ; los tres primeros, arriba
	ld a,001h		;51de   ; los demas, en la fila de abajo
	jp escribe_sigla		;51e0
fila_de_arriba:
	xor a			;51e3
escribe_sigla:
	add a,016h		;51e4   ; fila 22 o 23
	ld c,a			;51e6
	call escribe_texto		;51e7   ; el texto HL en la columna E, fila C, del color de la pila
	pop bc			;51ea
	pop de			;51eb
	inc e			;51ec   ; uno mas pintado
objeto_siguiente:
	pop af			;51ed
	inc a			;51ee   ; el objeto siguiente
	jp mira_objeto		;51ef   ; y otra vuelta

; ----------------------------------------------------------------------
; DATOS txt_firma: "COMPUTER DESIGN BY", "SATORU MIKI" y "HIROYUKI FUJIWARA"
;   0x51f2..0x5223  (49 bytes)
DATA_txt_firma:
	defb 043h,04fh,04dh,050h,055h,054h,045h,052h,020h,044h,045h,053h,049h,047h,04eh,020h,042h,059h,000h	; 51f2  COMPUTER DESIGN BY.
	defb 053h,041h,054h,04fh,052h,055h,020h,04dh,049h,04bh,049h,000h	; 5205  SATORU MIKI.
	defb 048h,049h,052h,04fh,059h,055h,04bh,049h,020h,046h,055h,04ah,049h,057h,041h,052h,041h,000h	; 5211  HIROYUKI FUJIWARA.

; ======================================================================
; CODIGO 0x5223..0x539c  (377 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== LA PORTADA =====
; ----------------------------------------------------------------------
portada:
	call limpia_pantalla		;5223   ; SCREEN 2, sin sprites y apagada hasta que todo este puesto
	ld bc,00360h		;5226   ; 108 caracteres del rotulo
	ld de,00008h		;5229   ; en el primer tercio
	ld hl,0a468h		;522c   ; el rotulo de la portada: 98 caracteres
	call copia_a_vram		;522f   ; BC bytes de HL (memoria) a DE (VRAM)
	ld bc,00360h		;5232   ; y en el segundo
	ld de,00808h		;5235   ; el segundo tercio
	ld hl,0a468h		;5238   ; el rotulo de la portada: 98 caracteres
	call copia_a_vram		;523b   ; BC bytes de HL (memoria) a DE (VRAM)
	ld c,0a1h		;523e   ; amarillo sobre negro
	ld de,01000h		;5240   ; en los dos tercios
	ld hl,02000h		;5243   ; la tabla de colores
	call rellena_vram		;5246   ; DE bytes de valor C desde HL
	ld l,006h		;5249   ; de la fila 6
	ld a,001h		;524b   ; los caracteres, desde el 1
	ld (0e3bbh),a		;524d   ; el caracter del rotulo: 1
rotulo_fila:
	ld a,l			;5250
	cp 00ch		;5251   ; a la 11
	jp nc,firma		;5253   ; ya estan las seis filas
	xor a			;5256
	ld (0e3bah),a		;5257   ; la columna del rotulo: a cero
	push hl			;525a
	ld h,000h		;525b
	add hl,hl			;525d   ; por 32 columnas
	add hl,hl			;525e
	add hl,hl			;525f
	add hl,hl			;5260
	add hl,hl			;5261
	ld bc,01806h		;5262   ; desde la columna 6
	add hl,bc			;5265
	ld (0e3bch),hl		;5266   ; guarda la casilla del rotulo
rotulo_caracter:
	cp 012h		;5269   ; dieciocho por fila
	jp nc,rotulo_fila_siguiente		;526b   ; fila acabada
	ld a,(0e3bbh)		;526e   ; el caracter del rotulo
	inc a			;5271   ; el siguiente
	ld (0e3bbh),a		;5272   ; guarda el caracter del rotulo
	push af			;5275
	dec a			;5276
	ld e,a			;5277
	ld hl,(0e3bch)		;5278   ; la casilla del rotulo
	inc hl			;527b
	ld (0e3bch),hl		;527c   ; guarda la casilla del rotulo
	dec hl			;527f
	call escribe_vram		;5280   ; lo escribe
	pop af			;5283
	cp 009h		;5284   ; la primera fila solo lleva ocho: el caracter 9 ya va en la siguiente
	jp z,rotulo_fila_siguiente		;5286   ; la primera se queda corta
	ld a,(0e3bah)		;5289   ; una columna mas
	inc a			;528c
	ld (0e3bah),a		;528d   ; guarda la columna del rotulo
	jp rotulo_caracter		;5290   ; y otra vuelta
rotulo_fila_siguiente:
	pop hl			;5293
	inc l			;5294
	jp rotulo_fila		;5295   ; y otra vuelta
firma:
	ld c,0f1h		;5298   ; blanco
	push bc			;529a
	ld c,011h		;529b   ; fila 17
	ld e,006h		;529d   ; columna 6
	ld hl,051f2h		;529f   ; "COMPUTER DESIGN BY"
	call escribe_texto		;52a2   ; el texto HL en la columna E, fila C, del color de la pila
	pop bc			;52a5
	ld c,0f1h		;52a6
	push bc			;52a8
	ld c,013h		;52a9   ; fila 19
	ld e,00ch		;52ab   ; columna 12
	ld hl,05205h		;52ad   ; "SATORU MIKI"
	call escribe_texto		;52b0   ; el texto HL en la columna E, fila C, del color de la pila
	pop bc			;52b3
	ld c,0f1h		;52b4
	push bc			;52b6
	ld c,014h		;52b7   ; fila 20
	ld e,00ch		;52b9   ; columna 12
	ld hl,05211h		;52bb   ; "HIROYUKI FUJIWARA"
	call escribe_texto		;52be   ; el texto HL en la columna E, fila C, del color de la pila
	pop bc			;52c1
	ld e,001h		;52c2
	ld a,0e2h		;52c4   ; pantalla encendida
	call pon_registro		;52c6   ; el registro A del VDP, con el valor E
espera_en_la_portada:
	call lee_boton		;52c9   ; el boton: mando 2, mando 1 o la barra
	or a			;52cc   ; boton apretado
	jp nz,boton_en_la_portada		;52cd   ; a empezar
	ld a,001h		;52d0   ; pide la musica una y otra vez: al acabar vuelve a empezar
	ld (0eafdh),a		;52d2   ; la musica pedida: 1
	jp espera_en_la_portada		;52d5   ; y otra vuelta
boton_en_la_portada:
	call lee_direccion		;52d8   ; si a la vez se empuja hacia arriba...
	dec a			;52db   ; 1: arriba
	jp nz,desde_el_principio		;52dc   ; a la ronda 1
	ld hl,(0e2f9h)		;52df   ; ...sigue desde el principio de la ultima ronda
	ld (0e2f7h),hl		;52e2   ; guarda por donde va la lista de la ronda
	ret			;52e5
desde_el_principio:
	ld hl,0ba5ch		;52e6   ; la ronda 1
	ld (0e2f7h),hl		;52e9   ; guarda por donde va la lista de la ronda
	xor a			;52ec
	ld (0e3a1h),a		;52ed   ; la ronda, desde 0: a cero
	ret			;52f0
quita_sprite:		; Un sprite A fuera de la pantalla, sin dibujo y de color E; nadie la llama
	ld l,a			;52f1
	ld h,000h		;52f2
	add hl,hl			;52f4   ; cuatro bytes por sprite
	add hl,hl			;52f5
	push bc			;52f6
	ld bc,01b00h		;52f7   ; la tabla de sprites
	add hl,bc			;52fa
	inc hl			;52fb
	push de			;52fc
	push hl			;52fd
	dec hl			;52fe
	ld e,0bfh		;52ff   ; y 0xBF: por debajo
	call escribe_vram		;5301   ; E, en la direccion HL de la VRAM
	pop hl			;5304
	inc hl			;5305
	ld (0e3c1h),hl		;5306   ; guarda la direccion del sprite
	dec hl			;5309
	ld e,000h		;530a   ; dibujo 0
	call escribe_vram		;530c   ; E, en la direccion HL de la VRAM
	pop de			;530f
	ld hl,(0e3c1h)		;5310   ; la direccion del sprite
	inc hl			;5313
	ld (0e3c1h),hl		;5314   ; guarda la direccion del sprite
	dec hl			;5317
	call escribe_vram		;5318   ; E, en la direccion HL de la VRAM
	pop de			;531b
	ld hl,(0e3c1h)		;531c   ; la direccion del sprite
	call escribe_vram		;531f   ; E, en la direccion HL de la VRAM
	ret			;5322
limpia_pantalla:		; SCREEN 2, sin sprites y apagada hasta que todo este puesto
	ld a,002h		;5323
	call pon_screen2		;5325   ; SCREEN 2 en limpio
	ld c,001h		;5328
	ld e,001h		;532a
	ld a,00fh		;532c   ; letra 15, fondo 1 y borde 1
	call pon_colores		;532e   ; letra A, fondo E y borde C
	ld e,001h		;5331
	ld a,0a2h		;5333   ; 0xA2: apagada, con interrupciones, sprites de 16 x 16
	call pon_registro		;5335   ; el registro A del VDP, con el valor E
	ld c,000h		;5338   ; las primeras 18 filas, al caracter 0
	ld de,00240h		;533a   ; dieciocho filas
	ld hl,01800h		;533d   ; el mapa
	call rellena_vram		;5340   ; DE bytes de valor C desde HL
	xor a			;5343   ; la cuenta de la musica
	ld (0e3c0h),a		;5344   ; la cuenta de interrupciones de la musica, de 0 a 5: a cero
	ret			;5347
pinta_letra:		; El caracter C en la columna A, fila E, de color el que va en la pila. No usa el mapa: escribe el dibujo donde este esa casilla, como en una pantalla de puntos
	ld l,a			;5348
	ld a,c			;5349
	ld b,e			;534a
	ld c,000h		;534b   ; B la fila (el tercio y la fila), C a cero
	push hl			;534d
	push af			;534e
	ld a,e			;534f
	ld (0e3c3h),a		;5350   ; guarda la fila de la letra
	pop af			;5353
	ld h,000h		;5354
	add hl,hl			;5356   ; por ocho
	add hl,hl			;5357
	add hl,hl			;5358
	add hl,bc			;5359   ; mas 256 por fila: el sitio en la tabla de dibujos
	ld e,l			;535a
	ld d,h			;535b
	ld (0e3c4h),hl		;535c   ; guarda donde va el dibujo de la letra
	sub 020h		;535f   ; el juego de letras empieza en el espacio
	ld l,a			;5361
	ld h,000h		;5362
	add hl,hl			;5364   ; ocho bytes cada una
	add hl,hl			;5365
	add hl,hl			;5366
	ld bc,0bcdeh		;5367   ; el juego de letras
	add hl,bc			;536a
	ld bc,00008h		;536b   ; el dibujo
	call copia_a_vram		;536e   ; BC bytes de HL (memoria) a DE (VRAM)
	ld hl,00004h		;5371   ; el color, que venia en la pila
	add hl,sp			;5374   ; en la pila
	ld c,(hl)			;5375
	push bc			;5376
	ld hl,(0e3c4h)		;5377   ; donde va el dibujo de la letra
	ld bc,02000h		;537a   ; la tabla de colores
	add hl,bc			;537d
	ld de,00008h		;537e   ; ocho filas del mismo color
	pop bc			;5381
	call rellena_vram		;5382   ; DE bytes de valor C desde HL
	pop bc			;5385   ; y ahora el mapa
	ld b,000h		;5386
	ld hl,(0e3c3h)		;5388   ; fila por 32
	ld h,000h		;538b
	add hl,hl			;538d   ; por 32
	add hl,hl			;538e
	add hl,hl			;538f
	add hl,hl			;5390
	add hl,hl			;5391
	add hl,bc			;5392
	ld bc,01800h		;5393   ; la casilla
	add hl,bc			;5396
	ld e,l			;5397   ; el caracter que toca es la propia posicion: cada casilla, el suyo
	call escribe_vram		;5398   ; E, en la direccion HL de la VRAM
	ret			;539b

; ----------------------------------------------------------------------
; DATOS colores_de_energia: Los diez trozos de la barra de energia: rojo,
;   amarillo, azul, verde
;   0x539c..0x53a6  (10 bytes)
DATA_colores_de_energia:
	defb 081h,0a1h,071h,071h,021h,021h,021h,021h,011h,011h	; 539c  ..qq!!!!..

; ======================================================================
; CODIGO 0x53a6..0x5538  (402 bytes)
; ======================================================================


pinta_energia:		; La barra de energia: valor E, en la fila A
	ld (0e3c6h),a		;53a6   ; guarda la fila de la barra
	ld c,e			;53a9
	ld b,000h		;53aa
	ld l,c			;53ac
	ld h,b			;53ad
	ld (0e3c7h),hl		;53ae   ; guarda la energia que queda por pintar
	xor a			;53b1
trozo_de_energia:
	cp 00ah		;53b2   ; diez trozos
	ret nc			;53b4   ; los diez trozos
	push af			;53b5
	ld hl,(0e3c7h)		;53b6   ; lo que queda
	ex de,hl			;53b9
	ld hl,00000h		;53ba   ; contra cero
	call compara_con_signo		;53bd   ; comparacion con signo
	jp nc,trozo_vacio		;53c0   ; ya no queda: hueco
	ld e,024h		;53c3   ; "$": el trozo lleno
	ld hl,(0e3c7h)		;53c5   ; la energia que queda por pintar
	ld bc,0fff8h		;53c8   ; ocho puntos de energia por trozo
	add hl,bc			;53cb
	ld (0e3c7h),hl		;53cc   ; guarda la energia que queda por pintar
	jp pinta_trozo		;53cf
trozo_vacio:
	ld e,020h		;53d2   ; un espacio
pinta_trozo:
	pop af			;53d4
	ld l,a			;53d5
	ld h,000h		;53d6
	ld bc,0539ch		;53d8   ; su color
	add hl,bc			;53db
	ld l,(hl)			;53dc
	push af			;53dd
	push hl			;53de
	ld c,e			;53df
	ld hl,(0e3c6h)		;53e0   ; la fila de la barra
	ld e,l			;53e3
	add a,007h		;53e4   ; desde la columna 7
	call pinta_letra		;53e6   ; el caracter C en la columna A, fila E, de color el que va en la pila
	pop bc			;53e9
	pop af			;53ea
	inc a			;53eb
	jp trozo_de_energia		;53ec   ; y otra vuelta
escribe_texto:		; El texto HL en la columna E, fila C, del color de la pila; acaba en cero
	ld a,e			;53ef
	ld (0e3c9h),a		;53f0   ; guarda la columna del texto
	ex de,hl			;53f3
letra_del_texto:
	ld a,(de)			;53f4
	or a			;53f5   ; el cero del final
	ret z			;53f6   ; fin del texto
	ld hl,0e3cah		;53f7   ; la fila del texto
	ld (hl),c			;53fa
	ld hl,00002h		;53fb   ; el color
	add hl,sp			;53fe   ; en la pila
	ld l,(hl)			;53ff
	push de			;5400
	push hl			;5401
	ld a,(de)			;5402   ; la letra
	ld c,a			;5403
	push bc			;5404
	ld hl,0e3cah		;5405   ; la fila del texto
	ld c,(hl)			;5408
	ld e,c			;5409
	ld a,(0e3c9h)		;540a   ; la columna avanza
	inc a			;540d
	ld (0e3c9h),a		;540e   ; guarda la columna del texto
	dec a			;5411
	ld hl,0e3cah		;5412   ; la fila del texto
	ld (hl),c			;5415
	pop bc			;5416
	call pinta_letra		;5417   ; el caracter C en la columna A, fila E, de color el que va en la pila
	pop bc			;541a
	pop de			;541b
	inc de			;541c
	ld hl,0e3cah		;541d   ; la fila del texto
	ld c,(hl)			;5420
	jp letra_del_texto		;5421   ; y otra vuelta
escribe_numero:		; HL en decimal, con E cifras y ceros delante
	push bc			;5424   ; diez bytes en la pila para las cifras
	push bc			;5425
	push bc			;5426
	push bc			;5427
	push bc			;5428
	ld a,e			;5429
	ld (0e3cbh),a		;542a   ; guarda la cifra que toca
	ld a,l			;542d
	sub 0e9h		;542e   ; 65.001
	ld a,h			;5430
	sbc a,0fdh		;5431
	jp c,numero_cabe		;5433   ; cabe
	ld hl,00000h		;5436   ; de 65.001 en adelante escribe 0
numero_cabe:
	ld a,c			;5439
	ld (0e3cch),a		;543a   ; guarda la fila del numero
	ld c,e			;543d
	ld b,000h		;543e
	push hl			;5440
	ld hl,00002h		;5441
	add hl,sp			;5444   ; en la pila
	add hl,bc			;5445   ; el cero del final
	ld (hl),000h		;5446
	pop hl			;5448
saca_cifra:
	ld de,0000ah		;5449   ; entre diez
	push hl			;544c
	call divide_16		;544d   ; HL entre DE: el cociente en HL y el resto en DE
	ld a,e			;5450   ; el resto: la cifra
	add a,030h		;5451   ; en letra
	push af			;5453   ; de derecha a izquierda
	ld a,(0e3cbh)		;5454   ; la cifra que toca
	dec a			;5457
	ld (0e3cbh),a		;5458   ; guarda la cifra que toca
	ld c,a			;545b
	ld b,000h		;545c
	ld hl,00004h		;545e
	add hl,sp			;5461   ; en la pila
	add hl,bc			;5462
	pop af			;5463
	ld (hl),a			;5464
	pop hl			;5465
	ld de,0000ah		;5466
	call divide_16		;5469   ; el cociente
	ld a,l			;546c
	sub 001h		;546d   ; hasta que quede en cero
	ld a,h			;546f
	sbc a,000h		;5470
	jp nc,saca_cifra		;5472
rellena_con_ceros:
	ld a,(0e3cbh)		;5475   ; la cifra que toca
	or a			;5478   ; mira si es cero
	jp z,escribe_cifras		;5479   ; ya estan todas
	dec a			;547c
	ld (0e3cbh),a		;547d   ; guarda la cifra que toca
	ld c,a			;5480
	ld b,000h		;5481
	ld hl,00000h		;5483
	add hl,sp			;5486   ; en la pila
	add hl,bc			;5487
	ld (hl),030h		;5488   ; "0"
	jp rellena_con_ceros		;548a   ; y otra vuelta
escribe_cifras:
	ld hl,0000eh		;548d   ; el color, que venia en la pila
	add hl,sp			;5490   ; en la pila
	ld l,(hl)			;5491
	push hl			;5492
	ld hl,0e3cch		;5493   ; la fila del numero
	ld e,(hl)			;5496
	ld hl,0000eh		;5497
	add hl,sp			;549a   ; en la pila
	ld c,(hl)			;549b
	ld hl,00002h		;549c
	add hl,sp			;549f   ; en la pila
	call escribe_texto		;54a0   ; el texto HL en la columna E, fila C, del color de la pila
	pop bc			;54a3   ; deja la pila como estaba
	pop bc			;54a4
	pop bc			;54a5
	pop bc			;54a6
	pop bc			;54a7
	pop bc			;54a8
	ret			;54a9
carga_sprite:		; Los 32 bytes de HL al sprite E
	ld (0e3cdh),hl		;54aa   ; guarda el dibujo del sprite
	xor a			;54ad
	ld l,e			;54ae
	ld h,000h		;54af
	add hl,hl			;54b1   ; 32 bytes por sprite
	add hl,hl			;54b2
	add hl,hl			;54b3
	add hl,hl			;54b4
	add hl,hl			;54b5
	ld bc,03800h		;54b6   ; la tabla de dibujos de los sprites
	add hl,bc			;54b9
	ld (0e3cfh),hl		;54ba   ; guarda el sitio del sprite
carga_sprite_byte:
	cp 020h		;54bd   ; treinta y dos
	ret nc			;54bf   ; los 32 bytes
	ld hl,(0e3cdh)		;54c0   ; el dibujo del sprite
	push af			;54c3
	ld a,(hl)			;54c4
	inc hl			;54c5
	ld (0e3cdh),hl		;54c6   ; guarda el dibujo del sprite
	ld e,a			;54c9
	ld hl,(0e3cfh)		;54ca   ; el sitio del sprite
	inc hl			;54cd
	ld (0e3cfh),hl		;54ce   ; guarda el sitio del sprite
	dec hl			;54d1
	call escribe_vram		;54d2   ; E, en la direccion HL de la VRAM
	pop af			;54d5
	inc a			;54d6
	jp carga_sprite_byte		;54d7   ; y otra vuelta
carga_caracteres:		; Cuatro caracteres de HL en el E y los tres siguientes, en los tres tercios; de color C, o de los colores que vengan detras si C es cero
	ld (0e3d1h),hl		;54da   ; guarda el dibujo de los caracteres
	ld l,e			;54dd
	ld a,c			;54de
	ld (0e3d3h),a		;54df   ; guarda el color de los caracteres
	xor a			;54e2
	ld h,000h		;54e3
	add hl,hl			;54e5   ; por ocho
	add hl,hl			;54e6
	add hl,hl			;54e7
	ld (0e3d4h),hl		;54e8   ; guarda el sitio de los caracteres
carga_en_tercio:
	cp 003h		;54eb   ; tres tercios
	ret nc			;54ed   ; los tres tercios
	ld e,l			;54ee
	ld d,h			;54ef
	push hl			;54f0
	push af			;54f1
	ld hl,(0e3d1h)		;54f2   ; el dibujo de los caracteres
	ld bc,00020h		;54f5   ; cuatro caracteres
	push hl			;54f8
	call copia_a_vram		;54f9   ; BC bytes de HL (memoria) a DE (VRAM)
	ld a,(0e3d3h)		;54fc   ; el color de los caracteres
	pop hl			;54ff   ; que color
	or a			;5500   ; cero: los colores vienen detras del dibujo
	jp z,colores_de_detras		;5501   ; cada fila con su color
	ld c,a			;5504
	push bc			;5505
	ld hl,(0e3d4h)		;5506   ; el sitio de los caracteres
	ld bc,02000h		;5509   ; la tabla de colores
	add hl,bc			;550c
	ld de,00020h		;550d   ; todo del mismo color
	pop bc			;5510
	call rellena_vram		;5511   ; DE bytes de valor C desde HL
	jp tercio_siguiente		;5514
colores_de_detras:
	push hl			;5517
	ld hl,(0e3d4h)		;5518   ; el sitio de los caracteres
	ld bc,02000h		;551b   ; la tabla de colores
	add hl,bc			;551e
	ex de,hl			;551f
	pop hl			;5520
	ld bc,00020h		;5521   ; los 32 bytes de detras
	add hl,bc			;5524
	ld bc,00020h		;5525
	call copia_a_vram		;5528   ; BC bytes de HL (memoria) a DE (VRAM)
tercio_siguiente:
	pop af			;552b
	inc a			;552c
	pop hl			;552d
	ld bc,00800h		;552e   ; el tercio siguiente, 2 KB mas alla
	add hl,bc			;5531
	ld (0e3d4h),hl		;5532   ; guarda el sitio de los caracteres
	jp carga_en_tercio		;5535   ; y otra vuelta

; ----------------------------------------------------------------------
; DATOS cuartos_cruzados: Al dar la vuelta a un dibujo de 32 x 32, los cuartos
;   de la izquierda pasan a la derecha
;   0x5538..0x5540  (8 bytes)
DATA_cuartos_cruzados:
	defw 00020h	; 5538
	defw 0ffe0h	; 553a
	defw 00020h	; 553c
	defw 0ffe0h	; 553e

; ======================================================================
; CODIGO 0x5540..0x5774  (564 bytes)
; ======================================================================


carga_robot_que_gira:		; Cuatro sprites de HL en el E y, C sprites mas alla, los mismos en espejo
	ld (0e3d6h),hl		;5540   ; guarda el dibujo que se copia
	ld hl,0ffe0h		;5543   ; 32 bytes en la pila
	add hl,sp			;5546   ; en la pila
	ld sp,hl			;5547
	ld hl,0e3d8h		;5548   ; lo que hay hasta el sitio del espejo
	ld (hl),c			;554b
	ld hl,(0e3d6h)		;554c   ; el dibujo que se copia
	ld (0e3d6h),hl		;554f   ; guarda el dibujo que se copia
	xor a			;5552
	ld l,e			;5553
	ld h,000h		;5554
	add hl,hl			;5556   ; por 8
	add hl,hl			;5557
	add hl,hl			;5558   ; ocho bytes por dibujo
	ld bc,03800h		;5559   ; la tabla de dibujos de los sprites
	add hl,bc			;555c
cuarto_del_robot:
	cp 004h		;555d   ; cuatro cuartos
	jp nc,robot_cargado		;555f   ; los cuatro cuartos
	ld (0e3d9h),a		;5562   ; guarda el cuarto que toca
	ld e,l			;5565
	ld d,h			;5566
	push hl			;5567
	ld (0e3dah),hl		;5568   ; guarda el sitio del cuarto
	ld hl,(0e3d6h)		;556b   ; el dibujo que se copia
	ld bc,00020h		;556e
	push hl			;5571
	call copia_a_vram		;5572   ; tal cual
	ld hl,00004h		;5575
	add hl,sp			;5578   ; en la pila
	ex de,hl			;5579
	pop hl			;557a
	push hl			;557b
	call espejo_de_sprite		;557c   ; en espejo, en la pila
	ld hl,(0e3d9h)		;557f   ; el cuarto que toca
	ld h,000h		;5582
	push hl			;5584
	add hl,hl			;5585   ; dos bytes por direccion
	ld bc,05538h		;5586   ; cambiado con el de al lado
	add hl,bc			;5589
	ld c,(hl)			;558a
	inc hl			;558b
	ld b,(hl)			;558c
	ld hl,(0e3d8h)		;558d   ; lo que hay hasta el sitio del espejo
	ld h,000h		;5590
	add hl,hl			;5592   ; el sitio del espejo
	add hl,hl			;5593
	add hl,hl			;5594
	add hl,bc			;5595
	ex de,hl			;5596
	ld hl,(0e3dah)		;5597   ; el sitio del cuarto
	ex de,hl			;559a
	add hl,de			;559b
	ex de,hl			;559c
	ld bc,00020h		;559d   ; un sprite
	ld hl,00006h		;55a0
	add hl,sp			;55a3   ; en la pila
	call copia_a_vram		;55a4   ; y a la VRAM
	dec sp			;55a7
	pop af			;55a8
	inc sp			;55a9
	inc a			;55aa
	pop hl			;55ab
	ld bc,00020h		;55ac
	add hl,bc			;55af
	ld (0e3d6h),hl		;55b0   ; guarda el dibujo que se copia
	pop de			;55b3
	ld hl,00020h		;55b4
	add hl,de			;55b7
	jp cuarto_del_robot		;55b8   ; y otra vuelta
robot_cargado:
	ld hl,00020h		;55bb   ; devuelve la pila
	add hl,sp			;55be   ; en la pila
	ld sp,hl			;55bf
	ret			;55c0

; ----------------------------------------------------------------------
; ===== LA INTERRUPCION =====
; ----------------------------------------------------------------------
cada_interrupcion:
	ld hl,0e397h		;55c1   ; interrupciones desde la ultima vuelta
	inc (hl)			;55c4   ; uno mas
	ld a,(0e3c0h)		;55c5   ; la cuenta de interrupciones de la musica, de 0 a 5
	inc a			;55c8
	ld (0e3c0h),a		;55c9   ; guarda la cuenta de interrupciones de la musica, de 0 a 5
	cp 006h		;55cc   ; seis: la musica avanza un paso
	jp c,cambia_tabla_de_sprites		;55ce   ; aun no
	xor a			;55d1
	ld (0e3c0h),a		;55d2   ; la cuenta de interrupciones de la musica, de 0 a 5: a cero
cambia_tabla_de_sprites:
	ld e,005h		;55d5   ; el registro 5: donde esta la tabla de sprites
	ld a,(0e3beh)		;55d7   ; cual de las dos tablas de sprites se ve
	xor 001h		;55da   ; 0x1B00 y 0x1B80, una interrupcion cada una
	ld (0e3beh),a		;55dc   ; en la segunda los enemigos van en orden contrario: si hay mas de cuatro en una linea, desaparecen a turnos
	call pon_registro		;55df   ; el registro A del VDP, con el valor E
	ld a,(0eafdh)		;55e2   ; la musica pedida
	or a			;55e5   ; sin musica pedida
	jp z,avanza_musica		;55e6   ; sigue la que haya
	ld hl,0eafeh		;55e9   ; la musica que suena
	ld a,(0eafdh)		;55ec   ; la musica pedida
	cp (hl)			;55ef   ; es la que ya suena
	jp z,avanza_musica		;55f0   ; es la misma
	ld a,(0eafdh)		;55f3   ; la musica pedida
	call empieza_musica		;55f6   ; empieza la nueva
	jp mira_efectos		;55f9
avanza_musica:
	ld a,(0e3c0h)		;55fc   ; la cuenta de interrupciones de la musica, de 0 a 5
	or a			;55ff   ; mira si es cero
	jp nz,mira_efectos		;5600   ; cinco de cada seis veces, nada
	ld a,(0eafeh)		;5603   ; la musica que suena
	or a			;5606   ; mira si es cero
	jp z,mira_efectos		;5607   ; no suena nada
	call paso_de_la_musica		;560a   ; un paso de las dos voces
mira_efectos:
	ld hl,0e3bfh		;560d   ; la cuenta de interrupciones de los efectos
	inc (hl)			;5610   ; uno mas
	ld hl,(0eaf4h)		;5611   ; los efectos pedidos, uno por bit
	ld a,l			;5614
	or h			;5615   ; no se ha pedido ninguno
	jp z,avanza_efecto		;5616   ; no hay nada nuevo
	ld hl,(0eaf4h)		;5619   ; los efectos pedidos, uno por bit
	ex de,hl			;561c
	ld hl,(0eaf6h)		;561d   ; el efecto que suena
	ld a,e			;5620
	sub l			;5621   ; la resta de 16 bits, para comparar
	ld a,d			;5622
	sbc a,h			;5623   ; suena otro mas importante: el nuevo se pierde
	jp c,avanza_efecto		;5624   ; no lo pisa
	ld hl,(0eaf4h)		;5627   ; los efectos pedidos, uno por bit
	call empieza_efecto		;562a   ; empieza el nuevo
	jp hincha_las_notas		;562d
avanza_efecto:
	ld a,(0e3bfh)		;5630   ; la cuenta de interrupciones de los efectos
	and 007h		;5633   ; un paso cada ocho interrupciones
	jp nz,hincha_las_notas		;5635   ; esta vez no
	ld hl,(0eaf6h)		;5638   ; el efecto que suena
	ld a,l			;563b
	or h			;563c
	jp z,hincha_las_notas		;563d   ; no suena ninguno
	call paso_del_efecto		;5640   ; el paso siguiente
hincha_las_notas:
	ld hl,00000h		;5643   ; los pedidos, atendidos
	ld (0eaf4h),hl		;5646   ; guarda los efectos pedidos, uno por bit
	xor a			;5649
	ld (0e3dch),a		;564a   ; la voz que toca: a cero
	ld hl,0eaffh		;564d   ; las dos voces de la musica
volumen_de_voz:
	cp 002h		;5650
	ret nc			;5652   ; las dos voces
	push hl			;5653
	push af			;5654
	add a,009h		;5655   ; registros 9 y 10: volumen
	push hl			;5657
	call lee_psg		;5658   ; el registro A del PSG
	pop hl			;565b
	or a			;565c   ; callada
	jp z,voz_siguiente		;565d   ; no suena
	ld bc,00005h		;5660   ; el tope de volumen
	add hl,bc			;5663
	cp (hl)			;5664   ; ya esta en su tope
	jp nc,voz_siguiente		;5665   ; ya esta arriba
	inc a			;5668   ; dos mas: cada nota empieza a 8 y sube a 12 en dos interrupciones
	inc a			;5669
	ld e,a			;566a
	ld a,(0e3dch)		;566b   ; la voz que toca
	add a,009h		;566e
	call escribe_psg		;5670   ; E, en el registro A del PSG
voz_siguiente:
	pop af			;5673
	inc a			;5674
	ld (0e3dch),a		;5675   ; guarda la voz que toca
	pop hl			;5678
	ld bc,0000bh		;5679   ; la voz siguiente
	add hl,bc			;567c
	jp volumen_de_voz		;567d   ; y otra vuelta
vuelca_sprite:		; El sprite HL boca abajo, en DE
	ld c,l			;5680
	ld b,h			;5681
	ex de,hl			;5682
	ld (0e3dfh),hl		;5683   ; guarda el dibujo de destino
	ld e,000h		;5686
fila_volcada:
	ld a,e			;5688   ; dieciseis filas
	cp 010h		;5689   ; las dieciseis filas
	ret nc			;568b
	ld a,00fh		;568c   ; de la 15 a la 0
	sub e			;568e   ; de abajo arriba
	ld l,a			;568f
	ld h,000h		;5690
	add hl,bc			;5692
	ld a,(hl)			;5693
	ld l,e			;5694
	ld h,000h		;5695
	push hl			;5697
	ld l,c			;5698
	ld h,b			;5699
	ld (0e3ddh),hl		;569a   ; guarda el dibujo de origen
	pop hl			;569d
	push hl			;569e
	ld hl,(0e3dfh)		;569f   ; el dibujo de destino
	ld c,l			;56a2
	ld b,h			;56a3
	pop hl			;56a4
	add hl,bc			;56a5
	ld (hl),a			;56a6
	ld a,01fh		;56a7   ; y la otra mitad
	sub e			;56a9   ; de la 31 a la 16
	ld l,a			;56aa
	ld h,000h		;56ab
	push de			;56ad
	push bc			;56ae
	push hl			;56af
	ld hl,(0e3ddh)		;56b0   ; el dibujo de origen
	ld c,l			;56b3
	ld b,h			;56b4
	pop hl			;56b5
	add hl,bc			;56b6
	push hl			;56b7
	ld l,c			;56b8
	ld h,b			;56b9
	ld (0e3ddh),hl		;56ba   ; guarda el dibujo de origen
	pop hl			;56bd
	ld b,(hl)			;56be
	ld a,e			;56bf
	add a,010h		;56c0   ; dieciseis bytes mas alla
	ld l,a			;56c2
	ld h,000h		;56c3
	pop de			;56c5
	add hl,de			;56c6
	ld (hl),b			;56c7
	pop de			;56c8
	inc e			;56c9
	ld hl,(0e3ddh)		;56ca   ; el dibujo de origen
	ld c,l			;56cd
	ld b,h			;56ce
	jp fila_volcada		;56cf   ; y otra vuelta
espejo_de_sprite:		; El sprite HL en espejo, en DE
	ld c,e			;56d2
	ld b,d			;56d3
	ld (0e3e1h),hl		;56d4   ; guarda el dibujo de origen
	ld l,000h		;56d7
fila_del_espejo:
	ld a,l			;56d9   ; dieciseis filas
	cp 010h		;56da   ; las dieciseis filas
	ret nc			;56dc
	ld a,080h		;56dd   ; el punto de la izquierda...
	push hl			;56df
	ld l,c			;56e0
	ld h,b			;56e1
	ld (0e3e3h),hl		;56e2   ; guarda el dibujo de destino
	pop hl			;56e5
	ld c,001h		;56e6   ; ...pasa a la derecha
	ld e,000h		;56e8
	push af			;56ea
	ld a,e			;56eb
	ld (0e3e7h),a		;56ec   ; guarda la mitad izquierda del espejo
	pop af			;56ef
	push af			;56f0
	ld a,e			;56f1
	ld (0e3e6h),a		;56f2   ; guarda la mitad derecha del espejo
	pop af			;56f5
punto_del_espejo:
	or a			;56f6
	jp z,apunta_fila		;56f7   ; los ocho puntos
	ld h,000h		;56fa
	push hl			;56fc
	ex de,hl			;56fd
	ld hl,(0e3e1h)		;56fe   ; el dibujo de origen
	ex de,hl			;5701
	add hl,de			;5702
	ld (0e3e5h),a		;5703   ; guarda el punto que se mira
	and (hl)			;5706   ; la mitad izquierda
	jp z,mira_la_otra_mitad		;5707   ; apagado
	ld a,(0e3e6h)		;570a   ; la mitad derecha del espejo
	or c			;570d   ; va a la derecha
	ld (0e3e6h),a		;570e   ; guarda la mitad derecha del espejo
mira_la_otra_mitad:
	dec sp			;5711
	pop af			;5712
	inc sp			;5713
	push af			;5714
	add a,010h		;5715   ; dieciseis bytes mas alla
	ld l,a			;5717
	ld h,000h		;5718
	add hl,de			;571a
	ld a,c			;571b
	and (hl)			;571c   ; la mitad derecha
	ld hl,(0e3e5h)		;571d   ; el punto que se mira
	or a			;5720
	jp z,punto_siguiente		;5721   ; apagado
	ld a,(0e3e7h)		;5724   ; la mitad izquierda del espejo
	ld e,a			;5727
	ld a,e			;5728
	or l			;5729   ; va a la izquierda
	ld e,a			;572a
	ld a,e			;572b
	ld (0e3e7h),a		;572c   ; guarda la mitad izquierda del espejo
punto_siguiente:
	ld a,l			;572f
	rrca			;5730   ; la mitad
	and 07fh		;5731   ; el punto siguiente
	push af			;5733
	ld a,c			;5734
	add a,a			;5735   ; un punto mas
	ld c,a			;5736
	pop af			;5737
	pop hl			;5738
	ld l,h			;5739
	jp punto_del_espejo		;573a   ; y otra vuelta
apunta_fila:
	ld h,000h		;573d
	push hl			;573f
	push hl			;5740
	ld hl,(0e3e3h)		;5741   ; el dibujo de destino
	ld c,l			;5744
	ld b,h			;5745
	pop hl			;5746
	add hl,bc			;5747
	ld a,(0e3e7h)		;5748   ; las dos mitades, cambiadas
	ld e,a			;574b
	ld (hl),e			;574c
	pop hl			;574d
	ld a,l			;574e
	add a,010h		;574f
	push hl			;5751
	ld l,a			;5752
	ld h,000h		;5753
	add hl,bc			;5755
	ld a,(0e3e6h)		;5756   ; la mitad derecha del espejo
	ld (hl),a			;5759
	pop hl			;575a
	inc l			;575b
	jp fila_del_espejo		;575c   ; y otra vuelta
rellena_memoria:		; DE bytes de valor C desde HL
	ld a,e			;575f
	or d			;5760
	ret z			;5761   ; ya esta
	ld a,c			;5762
	ld (hl),a			;5763
	inc hl			;5764
	dec de			;5765
	jp rellena_memoria		;5766   ; y otra vuelta
copia_memoria:		; BC bytes de HL a DE
	ld a,c			;5769
	or b			;576a
	ret z			;576b   ; ya esta
	ld a,(hl)			;576c
	inc hl			;576d
	ld (de),a			;576e
	inc de			;576f
	dec bc			;5770
	jp copia_memoria		;5771   ; y otra vuelta

; ----------------------------------------------------------------------
; DATOS movimientos: Las rutinas de movimiento: el disparo, las veinte
;   especies y la capsula
;   0x5774..0x57a0  (44 bytes)

; ----------------------------------------------------------------------
; ===== COMO SE MUEVE CADA ESPECIE =====
; Una rutina por especie. HL el enemigo y E las vueltas que lleva; dejan en 0xE30A y 0xE30B lo que avanza, en 0xE30C si dispara y como, y en el enemigo su dibujo.
; ----------------------------------------------------------------------
DATA_movimientos:
	defw 05811h,05831h,05888h,058dch,0591bh,05e59h,05f1fh,05a9fh,05b85h,05b01h,05a9fh	; 5774
	defw 05b85h,05b01h,05c4dh,05d92h,05d3ah,05cb9h,05cb9h,05a12h,0599ah,0599ah,057e3h	; 578a

; ======================================================================
; CODIGO 0x57a0..0x57f1  (81 bytes)
; ======================================================================


mueve_enemigo:		; Llama al movimiento de su especie, le deja disparar y lo avanza
	ex de,hl			;57a0
	xor a			;57a1   ; por si no dicen nada: quieto y sin disparar
	ld (0e30bh),a		;57a2   ; lo que se mueve en y: a cero
	ld (0e30ah),a		;57a5   ; lo que se mueve en x: a cero
	ld (0e30ch),a		;57a8   ; si dispara, y como: a cero
	ld hl,vuelta_del_movimiento		;57ab   ; ahi volvera la rutina
	push de			;57ae
	push hl			;57af
	ld hl,00002h		;57b0   ; la especie
	add hl,de			;57b3   ; su especie
	ld l,(hl)			;57b4
	ld h,000h		;57b5
	add hl,hl			;57b7   ; dos bytes por direccion
	ld bc,05774h		;57b8   ; la tabla
	add hl,bc			;57bb
	ld c,(hl)			;57bc
	inc hl			;57bd
	ld b,(hl)			;57be
	push bc			;57bf   ; el RET de abajo saltara a ella
	ld hl,00006h		;57c0   ; las vueltas que lleva
	add hl,de			;57c3
	push de			;57c4
	ld e,(hl)			;57c5   ; las vueltas que lleva
	pop hl			;57c6
	ret			;57c7   ; a la rutina de la especie
vuelta_del_movimiento:
	ld a,(0e30ch)		;57c8   ; si dispara, y como
	pop bc			;57cb
	push bc			;57cc
	or a			;57cd   ; no dispara
	jp z,avanza_y_choca		;57ce   ; no
	ld hl,00008h		;57d1   ; la y
	add hl,bc			;57d4
	ld e,(hl)			;57d5
	ld hl,00007h		;57d6   ; la x
	add hl,bc			;57d9
	ld a,(hl)			;57da
	call dispara_enemigo		;57db   ; dispara desde donde esta
avanza_y_choca:
	pop hl			;57de
	call avanza_enemigo		;57df
	ret			;57e2
mueve_capsula:		; Especie 21: un punto por vuelta a la izquierda, cambiando de color
	ld a,0ffh		;57e3   ; un punto a la izquierda
	ld (0e30ah),a		;57e5   ; lo que se mueve en x: 0xFF
	ld bc,0000bh		;57e8   ; el color
	add hl,bc			;57eb
	ld a,(hl)			;57ec   ; amarillo y rojo, una vuelta cada uno
	xor 002h		;57ed   ; cambia entre dos colores
	ld (hl),a			;57ef
	ret			;57f0

; ----------------------------------------------------------------------
; DATOS circulo_x: Dieciseis direcciones, desde arriba y en el sentido del
;   reloj: lo que se avanza en x
;   0x57f1..0x5801  (16 bytes)
DATA_circulo_x:
	defb 000h,001h,002h,003h,003h,003h,002h,001h,000h,0ffh,0feh,0fdh,0fdh,0fdh,0feh,0ffh	; 57f1  ................

; ----------------------------------------------------------------------
; DATOS circulo_y: Lo mismo en y
;   0x5801..0x5811  (16 bytes)
DATA_circulo_y:
	defb 0fdh,0fdh,0feh,0ffh,000h,001h,002h,003h,003h,003h,002h,001h,000h,0ffh,0feh,0fdh	; 5801  ................

; ======================================================================
; CODIGO 0x5811..0x5878  (103 bytes)
; ======================================================================


mueve_disparo_enemigo:		; Especie 0: recto en una de dieciseis direcciones
	ex de,hl			;5811
	ld hl,00004h		;5812   ; un dato suyo
	add hl,de			;5815
	ld l,(hl)			;5816
	ld h,000h		;5817
	ld bc,057f1h		;5819   ; dieciseis direcciones, desde arriba y en el sentido del reloj: lo que se avanza en x
	add hl,bc			;581c
	ld a,(hl)			;581d
	ld (0e30ah),a		;581e   ; guarda lo que se mueve en x
	ld hl,00004h		;5821   ; un dato suyo
	add hl,de			;5824
	ld l,(hl)			;5825
	ld h,000h		;5826
	ld bc,05801h		;5828   ; lo mismo en y
	add hl,bc			;582b
	ld a,(hl)			;582c
	ld (0e30bh),a		;582d   ; guarda lo que se mueve en y
	ret			;5830
mueve_especie_1:		; Recta a la izquierda, y un poco hacia el centro
	ld a,e			;5831
	ex de,hl			;5832
	or a			;5833
	jp nz,sigue_recta		;5834   ; solo en la primera vuelta
	ld hl,00004h		;5837   ; un dato suyo
	add hl,de			;583a
	ld a,(0e396h)		;583b   ; la cuenta que hace de azar
	and 004h		;583e   ; un bit del azar
	cpl			;5840   ; cambia el signo
	inc a			;5841
	sub 004h		;5842   ; avanza 4 u 8 puntos por vuelta
	ld (hl),a			;5844
	ld hl,00008h		;5845   ; la y
	add hl,de			;5848
	ld a,(hl)			;5849
	cp 041h		;584a   ; por debajo de la mitad sube, si acaso; por encima baja
	jp c,en_la_mitad_de_arriba		;584c   ; en la mitad de arriba
	ld a,001h		;584f
	jp apunta_desvio		;5851
en_la_mitad_de_arriba:
	xor a			;5854
apunta_desvio:
	ld h,a			;5855
	ld a,(0e396h)		;5856   ; la cuenta que hace de azar
	and 001h		;5859   ; o va recta
	sub h			;585b   ; uno menos si esta abajo
	ld hl,00005h		;585c   ; otro dato suyo
	add hl,de			;585f
	ld (hl),a			;5860
sigue_recta:
	ld hl,00004h		;5861   ; un dato suyo
	add hl,de			;5864
	ld a,(hl)			;5865
	ld (0e30ah),a		;5866   ; guarda lo que se mueve en x
	ld hl,00005h		;5869   ; otro dato suyo
	add hl,de			;586c
	ld a,(hl)			;586d
	ld (0e30bh),a		;586e   ; guarda lo que se mueve en y
	ld hl,0000dh		;5871   ; el dibujo
	add hl,de			;5874
	ld (hl),058h		;5875
	ret			;5877

; ----------------------------------------------------------------------
; DATOS onda_corta: Lo que sube y baja la especie 2
;   0x5878..0x5888  (16 bytes)
DATA_onda_corta:
	defb 0fdh,0fdh,0fdh,0fdh,0feh,0ffh,0ffh,000h,000h,001h,001h,002h,003h,003h,003h,003h	; 5878  ................

; ======================================================================
; CODIGO 0x5888..0x5913  (139 bytes)
; ======================================================================


mueve_especie_2:		; En ondas; dispara al pasar por la mitad
	ld a,0feh		;5888   ; dos puntos a la izquierda
	ld (0e30ah),a		;588a   ; lo que se mueve en x: 0xFE
	ld a,e			;588d
	and 00fh		;588e   ; dieciseis vueltas por media onda
	push hl			;5890
	ld l,a			;5891
	ld h,000h		;5892
	ld bc,05878h		;5894   ; lo que sube y baja la especie 2
	add hl,bc			;5897
	ld a,(hl)			;5898
	ld (0e30bh),a		;5899   ; guarda lo que se mueve en y
	pop hl			;589c
	ld bc,0000dh		;589d   ; el dibujo
	add hl,bc			;58a0
	ld a,(0e30bh)		;58a1   ; lo que se mueve en y
	cp 003h		;58a4   ; 3: bajando del todo
	jp nz,mira_si_sube		;58a6   ; no baja del todo
	ld a,030h		;58a9   ; ladeada hacia abajo
	jp pinta_especie_2		;58ab
mira_si_sube:
	ld a,(0e30bh)		;58ae   ; lo que se mueve en y
	cp 0fdh		;58b1   ; subiendo del todo
	jp nz,va_derecha		;58b3   ; no sube del todo
	ld a,038h		;58b6   ; ladeada hacia arriba
	jp pinta_especie_2		;58b8
va_derecha:
	ld a,034h		;58bb   ; derecha
pinta_especie_2:
	ld (hl),a			;58bd
	ld a,e			;58be
	and 010h		;58bf   ; la segunda media onda
	jp z,dispara_especie_2		;58c1   ; la otra media onda, al contrario; pero el dibujo ya estaba elegido, y se ladea al reves
	ld a,(0e30bh)		;58c4   ; lo que se mueve en y
	cpl			;58c7   ; cambia el signo
	inc a			;58c8
	ld (0e30bh),a		;58c9   ; guarda lo que se mueve en y
dispara_especie_2:
	ld a,(0e30dh)		;58cc   ; el nivel del enemigo
	add a,a			;58cf   ; dos disparos por nivel
	ld b,a			;58d0
	ld a,e			;58d1
	sub 06fh		;58d2   ; desde la vuelta 111
	cp b			;58d4
	ret nc			;58d5   ; ya no
	ld a,011h		;58d6   ; a una de ocho direcciones, desde arriba
	ld (0e30ch),a		;58d8   ; si dispara, y como: 0x11
	ret			;58db
mueve_especie_3:		; Sube 16 vueltas y baja otras 16 cruzando la pantalla
	ld a,0fch		;58dc   ; cuatro puntos hacia arriba
	ld (0e30bh),a		;58de   ; lo que se mueve en y: 0xFC
	ld a,e			;58e1
	and 01fh		;58e2   ; 32 vueltas y vuelta a empezar
	ld e,a			;58e4
	ld a,e			;58e5
	and 010h		;58e6   ; la primera mitad, solo sube
	jp z,sube_especie_3		;58e8   ; todavia sube
	ld a,0fch		;58eb   ; y luego baja en diagonal
	ld (0e30ah),a		;58ed   ; lo que se mueve en x: 0xFC
	ld a,(0e30bh)		;58f0   ; lo que se mueve en y
	cpl			;58f3   ; cambia el signo
	inc a			;58f4
	ld (0e30bh),a		;58f5   ; guarda lo que se mueve en y
	ld bc,0000dh		;58f8   ; el dibujo
	add hl,bc			;58fb
	ld (hl),0a0h		;58fc   ; el dibujo de bajar
	ld a,(0e30dh)		;58fe   ; el nivel del enemigo
	add a,a			;5901   ; dispara tantas veces como el doble de su nivel
	add a,e			;5902
	and 020h		;5903   ; se pasa de 32: dispara
	ret z			;5905
	ld a,015h		;5906   ; a cualquier direccion
	ld (0e30ch),a		;5908   ; si dispara, y como: 0x15
	ret			;590b
sube_especie_3:
	ld bc,0000dh		;590c   ; el dibujo
	add hl,bc			;590f
	ld (hl),09ch		;5910   ; el dibujo de subir
	ret			;5912

; ----------------------------------------------------------------------
; DATOS tramos_de_especie_4: Hacia donde va en cada tramo de doce vueltas: x y
;   y
;   0x5913..0x591b  (8 bytes)
DATA_tramos_de_especie_4:
	defb 0fch,0fch,004h,004h	; 5913
	defb 0fch,004h,000h,000h	; 5917

; ======================================================================
; CODIGO 0x591b..0x5974  (89 bytes)
; ======================================================================


mueve_especie_4:		; Sube en diagonal, baja en diagonal y retrocede
	ld a,e			;591b
	push hl			;591c
	ld (0e3e8h),hl		;591d   ; guarda el enemigo
	cp 026h		;5920   ; a la vuelta 38...
	jp c,dibujo_especie_4		;5922
	ld bc,00006h		;5925   ; las vueltas que lleva
	add hl,bc			;5928
	ld (hl),0ffh		;5929   ; ...vuelve a empezar
dibujo_especie_4:
	push af			;592b
	and 004h		;592c   ; cuatro vueltas cada dibujo
	jp z,otro_dibujo_4		;592e
	ld a,094h		;5931
	jp tramo_de_especie_4		;5933
otro_dibujo_4:
	ld a,098h		;5936
tramo_de_especie_4:
	ld hl,(0e3e8h)		;5938   ; el enemigo
	ld bc,0000dh		;593b   ; el dibujo
	add hl,bc			;593e
	ld (hl),a			;593f
	pop af			;5940
	ld b,00ch		;5941   ; doce vueltas por tramo: sube en diagonal, baja en diagonal, y retrocede
	call divide		;5943   ; A entre B: el cociente en A y el resto en B
	ld e,a			;5946
	ld l,e			;5947
	ld h,000h		;5948
	ld bc,05913h		;594a   ; hacia donde va en cada tramo de doce vueltas: x y y
	add hl,bc			;594d
	ld a,(hl)			;594e
	ld (0e30ah),a		;594f   ; guarda lo que se mueve en x
	ld l,e			;5952
	ld h,000h		;5953
	ld bc,05917h		;5955   ; y en y
	add hl,bc			;5958
	ld a,(hl)			;5959
	ld (0e30bh),a		;595a   ; guarda lo que se mueve en y
	ld a,e			;595d
	pop hl			;595e
	cp 003h		;595f   ; en las del cuarto tramo
	ret nz			;5961   ; no es ese tramo
	inc hl			;5962
	inc hl			;5963
	inc hl			;5964
	inc hl			;5965
	inc (hl)			;5966   ; cuenta
	ld a,(0e30dh)		;5967   ; el nivel del enemigo
	add a,(hl)			;596a
	cp 00fh		;596b   ; a las quince, menos el nivel, dispara siempre en ese tramo
	ret c			;596d   ; aun no
	ld a,051h		;596e   ; el segundo dibujo de disparo, a una de ocho direcciones
	ld (0e30ch),a		;5970   ; si dispara, y como: 0x51
	ret			;5973

; ----------------------------------------------------------------------
; DATOS onda_larga: De -8 a 8: la curva de las especies 7 a 12
;   0x5974..0x5994  (32 bytes)
DATA_onda_larga:
	defb 0f8h,0f9h,0f9h,0fah,0fah,0fbh,0fbh,0fch,0fch,0fdh,0fdh,0feh,0feh,0ffh,0ffh,000h	; 5974  ................
	defb 000h,001h,001h,002h,002h,003h,003h,004h,004h,005h,005h,006h,006h,007h,007h,008h	; 5984  ................

; ----------------------------------------------------------------------
; DATOS dibujos_de_19_y_20: El humo y las cuatro piezas
;   0x5994..0x599a  (6 bytes)
DATA_dibujos_de_19_y_20:
	defb 070h,084h,080h,07ch,050h,050h	; 5994

; ======================================================================
; CODIGO 0x599a..0x5a0d  (115 bytes)
; ======================================================================


mueve_especie_19:		; Tambien la 20. Vienen por el suelo sin verse, revientan el suelo y suben
	ld c,l			;599a
	ld b,h			;599b
	ld a,e			;599c
	cp 024h		;599d   ; 36 vueltas escondida
	jp nc,sube_girando		;599f   ; ya sube
	ld a,0feh		;59a2   ; dos puntos a la izquierda
	ld (0e30ah),a		;59a4   ; lo que se mueve en x: 0xFE
	ld a,e			;59a7
	sub 01ch		;59a8   ; las vueltas 28 y 29
	cp 002h		;59aa   ; dos vueltas
	jp nc,escondida		;59ac
	ld hl,0000dh		;59af   ; el dibujo
	add hl,bc			;59b2
	ld (hl),088h		;59b3   ; la explosion del suelo
	ld hl,00800h		;59b5   ; y su efecto
	ld (0eaf4h),hl		;59b8   ; guarda los efectos pedidos, uno por bit
	ret			;59bb
escondida:
	ld hl,0000dh		;59bc   ; el dibujo
	add hl,bc			;59bf
	ld (hl),000h		;59c0
	ret			;59c2
sube_girando:
	ld a,e			;59c3
	cp 05fh		;59c4   ; a la vuelta 95...
	jp c,cae_o_sube		;59c6   ; aun no
	ld hl,00002h		;59c9   ; la especie
	add hl,bc			;59cc
	ld a,(hl)			;59cd
	sub 00ch		;59ce   ; ...se convierte en la especie 7 u 8
	ld (hl),a			;59d0
	ld hl,00006h		;59d1   ; las vueltas que lleva
	add hl,bc			;59d4
	ld (hl),0ffh		;59d5   ; desde el principio
	ld a,001h		;59d7   ; y ya se le puede dar
	ld (bc),a			;59d9
cae_o_sube:
	ld a,e			;59da
	and 001h		;59db   ; una de cada dos vueltas
	ret z			;59dd   ; las pares, quieta
	ld a,e			;59de
	sub 020h		;59df
	rrca			;59e1   ; la mitad
	and 07fh		;59e2   ; de 0 a 31
	ld e,a			;59e4
	ld l,e			;59e5
	ld h,000h		;59e6
	push bc			;59e8
	ld bc,05974h		;59e9   ; sube con la curva larga: primero deprisa
	add hl,bc			;59ec
	ld a,(hl)			;59ed
	ld (0e30bh),a		;59ee   ; guarda lo que se mueve en y
	ld a,001h		;59f1   ; un punto a la derecha: el suelo se la lleva, pero menos
	ld (0e30ah),a		;59f3   ; lo que se mueve en x: 1
	ld a,e			;59f6
	dec a			;59f7
	dec a			;59f8
	ld b,005h		;59f9   ; un dibujo cada cinco pasos
	call divide		;59fb   ; A entre B: el cociente en A y el resto en B
	ld l,a			;59fe
	ld h,000h		;59ff
	ld bc,05994h		;5a01   ; el humo y las cuatro piezas
	add hl,bc			;5a04
	ld a,(hl)			;5a05
	pop bc			;5a06
	ld hl,0000dh		;5a07   ; el dibujo
	add hl,bc			;5a0a
	ld (hl),a			;5a0b
	ret			;5a0c

; ----------------------------------------------------------------------
; DATOS dibujos_de_18: Los cinco del giro
;   0x5a0d..0x5a12  (5 bytes)
DATA_dibujos_de_18:
	defb 070h,06ch,074h,078h,058h	; 5a0d

; ======================================================================
; CODIGO 0x5a12..0x5a97  (133 bytes)
; ======================================================================


mueve_especie_18:		; Pedazos que saltan del suelo y se van hacia la izquierda
	ld c,l			;5a12
	ld b,h			;5a13
	ld a,e			;5a14
	cp 00ah		;5a15   ; diez vueltas escondida
	jp nc,salta_18		;5a17   ; ya ha saltado
	ld a,0fch		;5a1a   ; cuatro puntos a la izquierda
	ld (0e30ah),a		;5a1c   ; lo que se mueve en x: 0xFC
	ld a,e			;5a1f
	sub 005h		;5a20   ; las vueltas 5 y 6
	cp 002h		;5a22   ; dos vueltas
	jp nc,aun_escondida		;5a24
	ld hl,0000dh		;5a27   ; el dibujo
	add hl,bc			;5a2a
	ld (hl),088h		;5a2b   ; la explosion del suelo
	ld hl,00800h		;5a2d   ; y su efecto
	ld (0eaf4h),hl		;5a30   ; guarda los efectos pedidos, uno por bit
	jp azar_del_salto		;5a33
aun_escondida:
	ld hl,0000dh		;5a36   ; el dibujo
	add hl,bc			;5a39
	ld (hl),000h		;5a3a
azar_del_salto:
	ld hl,0e39bh		;5a3c   ; con que fuerza subira, segun el jugador y el azar
	ld a,(0e396h)		;5a3f   ; la cuenta que hace de azar
	add a,(hl)			;5a42
	ld hl,0e39ah		;5a43   ; la x del jugador
	add a,(hl)			;5a46
	and 007h		;5a47   ; de 0 a 7
	ld hl,00004h		;5a49   ; un dato suyo
	add hl,bc			;5a4c
	ld (hl),a			;5a4d
	ret			;5a4e
salta_18:
	ld hl,00004h		;5a4f   ; un dato suyo
	add hl,bc			;5a52
	ld a,(hl)			;5a53
	ld (0e30bh),a		;5a54   ; guarda lo que se mueve en y
	ld a,e			;5a57
	cp 014h		;5a58   ; diez vueltas cogiendo carrera hacia la izquierda...
	jp nc,se_aleja		;5a5a   ; ya corre todo lo que puede
	ld a,00ah		;5a5d
	sub e			;5a5f
	ld (0e30ah),a		;5a60   ; guarda lo que se mueve en x
	ld a,(0e30bh)		;5a63   ; lo que se mueve en y
	rrca			;5a66   ; ...y subiendo a la mitad
	and 07fh		;5a67   ; la mitad
	ld (0e30bh),a		;5a69   ; guarda lo que se mueve en y
	jp dibuja_18		;5a6c
se_aleja:
	ld a,0f6h		;5a6f   ; y luego, diez puntos a la izquierda
	ld (0e30ah),a		;5a71   ; lo que se mueve en x: 0xF6
	ld e,014h		;5a74
	ld a,001h		;5a76   ; ya se le puede dar
	ld (bc),a			;5a78
dibuja_18:
	ld a,(0e30bh)		;5a79   ; hacia arriba
	cpl			;5a7c   ; cambia el signo
	inc a			;5a7d
	ld (0e30bh),a		;5a7e   ; guarda lo que se mueve en y
	ld a,e			;5a81
	push bc			;5a82
	ld b,005h		;5a83   ; cinco pasos por dibujo
	call divide		;5a85   ; A entre B: el cociente en A y el resto en B
	ld l,a			;5a88
	ld h,000h		;5a89
	ld bc,05a0dh		;5a8b   ; los cinco del giro
	add hl,bc			;5a8e
	ld a,(hl)			;5a8f
	pop bc			;5a90
	ld hl,0000dh		;5a91   ; el dibujo
	add hl,bc			;5a94
	ld (hl),a			;5a95
	ret			;5a96

; ----------------------------------------------------------------------
; DATOS dibujos_de_curva: Cuatro para las que vienen de abajo y cuatro para
;   las de arriba
;   0x5a97..0x5a9f  (8 bytes)
DATA_dibujos_de_curva:
	defb 054h,050h,0ach,050h	; 5a97
	defb 0c4h,0c0h,0c8h,0c0h	; 5a9b

; ======================================================================
; CODIGO 0x5a9f..0x5c1a  (379 bytes)
; ======================================================================


mueve_especie_7:		; Tambien la 10. En curva desde el suelo (7) o desde el techo (10)
	ld a,0feh		;5a9f   ; dos puntos a la izquierda
	ld (0e30ah),a		;5aa1   ; lo que se mueve en x: 0xFE
	ld a,e			;5aa4
	and 01fh		;5aa5   ; 32 vueltas de curva
	ld (0e3eah),hl		;5aa7   ; guarda el enemigo
	ld l,a			;5aaa
	ld h,000h		;5aab
	ld bc,05974h		;5aad   ; de -8 a 8: la curva de las especies 7 a 12
	add hl,bc			;5ab0
	push af			;5ab1
	ld a,(hl)			;5ab2
	ld (0e30bh),a		;5ab3   ; guarda lo que se mueve en y
	ld hl,(0e3eah)		;5ab6   ; el enemigo
	ex de,hl			;5ab9
	ld hl,00002h		;5aba   ; la especie
	add hl,de			;5abd
	ld a,(hl)			;5abe
	cp 00ah		;5abf   ; 10 o mas: del techo
	jp c,viene_de_abajo		;5ac1   ; del suelo
	ld a,001h		;5ac4
	jp pone_el_signo		;5ac6
viene_de_abajo:
	xor a			;5ac9
pone_el_signo:
	ld l,a			;5aca
	inc l			;5acb
	dec l			;5acc
	jp z,dibuja_7		;5acd   ; la de abajo, tal cual
	ld a,(0e30bh)		;5ad0   ; la de arriba, al contrario
	cpl			;5ad3   ; cambia el signo
	inc a			;5ad4
	ld (0e30bh),a		;5ad5   ; guarda lo que se mueve en y
dibuja_7:
	pop af			;5ad8
	push af			;5ad9
	rrca			;5ada   ; cada ocho vueltas, otro dibujo
	rrca			;5adb
	rrca			;5adc
	and 01fh		;5add   ; de 0 a 3
	ld c,a			;5adf
	ld b,000h		;5ae0
	ld h,000h		;5ae2
	add hl,hl			;5ae4   ; por 4
	add hl,hl			;5ae5
	add hl,bc			;5ae6
	ld bc,05a97h		;5ae7   ; cuatro para las que vienen de abajo y cuatro para las de arriba
	add hl,bc			;5aea
	ld a,(hl)			;5aeb
	ld hl,0000dh		;5aec   ; el dibujo
	add hl,de			;5aef
	ld (hl),a			;5af0
	ld a,(0e30dh)		;5af1   ; dos disparos por nivel
	add a,a			;5af4
	ld b,a			;5af5
	pop af			;5af6
	sub 00fh		;5af7   ; desde la vuelta 15
	cp b			;5af9
	ret nc			;5afa   ; ya no
	ld a,015h		;5afb   ; a cualquier direccion
	ld (0e30ch),a		;5afd   ; si dispara, y como: 0x15
	ret			;5b00
mueve_especie_9:		; Tambien la 12. Aparece despacio y se tira de lado hacia el jugador
	push hl			;5b01
	ld l,e			;5b02
	pop de			;5b03
	ld a,l			;5b04
	cp 020h		;5b05   ; 32 vueltas
	jp nc,ataca_9		;5b07   ; ya se ha tirado
	ld a,0feh		;5b0a   ; avanza despacio, dando saltos
	ld (0e30ah),a		;5b0c   ; lo que se mueve en x: 0xFE
	ld a,l			;5b0f
	and 007h		;5b10   ; ocho vueltas por salto
	add a,a			;5b12   ; por 4
	add a,a			;5b13
	inc a			;5b14
	inc a			;5b15
	ld l,a			;5b16
	ld h,000h		;5b17
	ld bc,05974h		;5b19   ; de -8 a 8: la curva de las especies 7 a 12
	add hl,bc			;5b1c
	ld a,(hl)			;5b1d
	ld (0e30bh),a		;5b1e   ; guarda lo que se mueve en y
	ld hl,00004h		;5b21   ; un dato suyo
	add hl,de			;5b24
	ld a,(0e39bh)		;5b25   ; la y del jugador
	cp 044h		;5b28   ; el jugador esta por debajo de 0x44
	jp nc,jugador_abajo		;5b2a   ; no hace falta
	ld a,001h		;5b2d
	jp apunta_giro_9		;5b2f
jugador_abajo:
	xor a			;5b32
apunta_giro_9:
	ld (hl),a			;5b33
	ld hl,0000dh		;5b34   ; el dibujo
	add hl,de			;5b37
	ld (hl),03ch		;5b38   ; el dibujo de esperar
	jp pone_el_signo_9		;5b3a
ataca_9:
	ld a,0f8h		;5b3d   ; ocho puntos por vuelta
	ld (0e30ah),a		;5b3f   ; lo que se mueve en x: 0xF8
	ld a,l			;5b42
	and 01fh		;5b43   ; y en curva, mas cerrada si el jugador estaba arriba
	ld h,l			;5b45
	push hl			;5b46
	ld l,a			;5b47
	ld h,000h		;5b48
	ld bc,05974h		;5b4a   ; de -8 a 8: la curva de las especies 7 a 12
	add hl,bc			;5b4d
	ld a,(hl)			;5b4e
	ld hl,00004h		;5b4f   ; un dato suyo
	add hl,de			;5b52
	ld b,(hl)			;5b53
	call dobla_a		;5b54   ; A por dos, B veces
	ld (0e30bh),a		;5b57   ; guarda lo que se mueve en y
	ld a,(0e30dh)		;5b5a   ; el nivel del enemigo
	ld b,a			;5b5d
	ld hl,00007h		;5b5e   ; dispara cada 8 vueltas, o cada 4, 2 o 1 segun el nivel
	call divide_por_dos		;5b61   ; HL partido por dos B veces
	pop af			;5b64
	and l			;5b65   ; no toca
	jp nz,pinta_ataque_9		;5b66   ; esta vez no
	ld a,011h		;5b69   ; a una de ocho direcciones
	ld (0e30ch),a		;5b6b   ; si dispara, y como: 0x11
pinta_ataque_9:
	ld hl,0000dh		;5b6e   ; el dibujo
	add hl,de			;5b71
	ld (hl),040h		;5b72   ; el dibujo de tirarse
pone_el_signo_9:
	ld hl,00002h		;5b74   ; la especie
	add hl,de			;5b77
	ld a,(hl)			;5b78
	cp 00ah		;5b79   ; la 12 viene de arriba: al contrario
	ret c			;5b7b   ; viene de abajo: tal cual
	ld a,(0e30bh)		;5b7c   ; lo que se mueve en y
	cpl			;5b7f   ; cambia el signo
	inc a			;5b80
	ld (0e30bh),a		;5b81   ; guarda lo que se mueve en y
	ret			;5b84
mueve_especie_8:		; Tambien la 11. Dos curvas distintas, y siete disparos en abanico
	ld a,0feh		;5b85   ; dos puntos a la izquierda
	ld (0e30ah),a		;5b87   ; lo que se mueve en x: 0xFE
	ld a,e			;5b8a
	and 03fh		;5b8b   ; 64 vueltas y vuelta a empezar
	ld e,a			;5b8d
	ld a,e			;5b8e
	rlca			;5b8f
	rlca			;5b90
	rlca			;5b91
	and 007h		;5b92   ; 0 o 1: en que mitad esta
	push af			;5b94
	ld a,e			;5b95
	and 020h		;5b96
	jp z,curva_doble		;5b98   ; en la segunda mitad, la curva a su paso
	ld a,e			;5b9b
	and 01fh		;5b9c
	jp lee_curva_8		;5b9e
curva_doble:
	ld a,e			;5ba1
	and 00fh		;5ba2   ; dieciseis pasos
	rrca			;5ba4   ; entre 8
	rrca			;5ba5
	rrca			;5ba6
	and 01fh		;5ba7
	ld b,a			;5ba9
	ld a,e			;5baa
	and 00fh		;5bab
	add a,a			;5bad   ; en la primera, el doble de deprisa
	add a,b			;5bae
lee_curva_8:
	ld (0e3ech),hl		;5baf   ; guarda el enemigo
	ld l,a			;5bb2
	ld h,000h		;5bb3
	ld bc,05974h		;5bb5   ; de -8 a 8: la curva de las especies 7 a 12
	add hl,bc			;5bb8
	ld a,(hl)			;5bb9
	pop bc			;5bba
	call dobla_a		;5bbb   ; y el doble de alta en la segunda mitad
	ld (0e30bh),a		;5bbe   ; guarda lo que se mueve en y
	ld a,e			;5bc1
	sub 02dh		;5bc2   ; vueltas 45 a 51
	cp 007h		;5bc4   ; siete vueltas
	jp nc,pone_el_signo_8		;5bc6   ; no dispara
	ld a,e			;5bc9
	sub 027h		;5bca   ; siete direcciones seguidas, de la 6 a la 12
	ld (0e30ch),a		;5bcc   ; guarda si dispara, y como
pone_el_signo_8:
	ld hl,(0e3ech)		;5bcf   ; el enemigo
	push hl			;5bd2
	inc hl			;5bd3
	inc hl			;5bd4
	ld a,(hl)			;5bd5
	cp 00ah		;5bd6   ; 11: viene de arriba
	jp c,viene_del_suelo_8		;5bd8   ; del suelo
	ld a,001h		;5bdb
	jp aplica_signo_8		;5bdd
viene_del_suelo_8:
	xor a			;5be0
aplica_signo_8:
	ld l,a			;5be1
	inc l			;5be2
	dec l			;5be3
	jp z,dibuja_8		;5be4   ; tal cual
	ld a,(0e30bh)		;5be7   ; lo que se mueve en y
	cpl			;5bea   ; cambia el signo
	inc a			;5beb
	ld (0e30bh),a		;5bec   ; guarda lo que se mueve en y
	ld a,(0e30ch)		;5bef   ; si dispara, y como
	or a			;5bf2   ; mira si es cero
	jp z,dibuja_8		;5bf3   ; si dispara...
	ld a,e			;5bf6
	sub 020h		;5bf7
	and 00fh		;5bf9   ; dando la vuelta: 14, 15, 0, 1...
	inc a			;5bfb
	ld (0e30ch),a		;5bfc   ; ...el abanico va hacia el otro lado
dibuja_8:
	ld a,e			;5bff
	rrca			;5c00   ; entre 16
	rrca			;5c01
	rrca			;5c02
	rrca			;5c03
	and 00fh		;5c04   ; de 0 a 3
	ld c,a			;5c06
	ld b,000h		;5c07
	ld h,000h		;5c09
	add hl,hl			;5c0b   ; por 4
	add hl,hl			;5c0c
	add hl,bc			;5c0d
	ld bc,05a97h		;5c0e   ; cuatro para las que vienen de abajo y cuatro para las de arriba
	add hl,bc			;5c11
	ld a,(hl)			;5c12
	pop hl			;5c13
	ld bc,0000dh		;5c14   ; el dibujo
	add hl,bc			;5c17
	ld (hl),a			;5c18
	ret			;5c19

; ----------------------------------------------------------------------
; DATOS vuelta_x: El rizo de la especie 13, en x
;   0x5c1a..0x5c32  (24 bytes)
DATA_vuelta_x:
	defb 0fch,0fch,0fdh,0fdh,0fdh,0fdh,0feh,0feh,0feh,0ffh,0ffh,000h,000h,001h,001h,002h,002h,002h,003h,003h,003h,003h,004h,004h	; 5c1a  ........................

; ----------------------------------------------------------------------
; DATOS vuelta_y: El rizo de la especie 13, en y
;   0x5c32..0x5c4a  (24 bytes)
DATA_vuelta_y:
	defb 000h,001h,001h,002h,002h,002h,003h,003h,003h,003h,004h,004h,004h,004h,003h,003h,003h,003h,002h,002h,002h,001h,001h,000h	; 5c32  ........................

; ----------------------------------------------------------------------
; DATOS dibujos_de_13
;   0x5c4a..0x5c4d  (3 bytes)
DATA_dibujos_de_13:
	defb 048h,04ch,0a8h	; 5c4a

; ======================================================================
; CODIGO 0x5c4d..0x5d8a  (317 bytes)
; ======================================================================


mueve_especie_13:		; Entra, hace un rizo hacia abajo y se vuelve por donde ha venido
	ld a,e			;5c4d
	cp 014h		;5c4e   ; 20 vueltas entrando
	jp nc,mira_el_rizo		;5c50   ; ya ha entrado
	ld a,0fch		;5c53   ; cuatro puntos a la izquierda
	ld (0e30ah),a		;5c55   ; lo que se mueve en x: 0xFC
	ld bc,0000dh		;5c58   ; el dibujo
	add hl,bc			;5c5b
	ld (hl),044h		;5c5c   ; el dibujo de ida
	ret			;5c5e
mira_el_rizo:
	cp 02ch		;5c5f   ; 24 vueltas de rizo
	jp c,hace_el_rizo		;5c61   ; aun esta en el rizo
	ld a,002h		;5c64   ; y se marcha hacia la derecha
	ld (0e30ah),a		;5c66   ; lo que se mueve en x: 2
	ld bc,0000dh		;5c69   ; el dibujo
	add hl,bc			;5c6c
	ld (hl),0a4h		;5c6d   ; el dibujo de vuelta
	ret			;5c6f
hace_el_rizo:
	ld (0e3eeh),a		;5c70   ; la vuelta del enemigo: 2
	ld a,(0e30dh)		;5c73   ; el nivel del enemigo
	ld b,a			;5c76
	push hl			;5c77
	ld hl,00007h		;5c78   ; dispara cada 8 vueltas, o cada 4, 2 o 1 segun el nivel
	call divide_por_dos		;5c7b   ; HL partido por dos B veces
	ld a,(0e3eeh)		;5c7e   ; la vuelta del enemigo
	sub 014h		;5c81
	ld e,a			;5c83
	ld a,e			;5c84
	and l			;5c85   ; no toca
	jp nz,lee_el_rizo		;5c86   ; esta vez no
	ld a,053h		;5c89   ; el segundo dibujo de disparo, a una de ocho direcciones, de abajo a arriba por la izquierda
	ld (0e30ch),a		;5c8b   ; si dispara, y como: 0x53
lee_el_rizo:
	ld l,e			;5c8e
	ld h,000h		;5c8f
	ld bc,05c1ah		;5c91   ; el rizo de la especie 13, en x
	add hl,bc			;5c94
	ld a,(hl)			;5c95
	ld (0e30ah),a		;5c96   ; guarda lo que se mueve en x
	ld l,e			;5c99
	ld h,000h		;5c9a
	ld bc,05c32h		;5c9c   ; el rizo de la especie 13, en y
	add hl,bc			;5c9f
	ld a,(hl)			;5ca0
	ld (0e30bh),a		;5ca1   ; guarda lo que se mueve en y
	ld a,e			;5ca4
	rrca			;5ca5   ; entre 8
	rrca			;5ca6
	rrca			;5ca7
	and 01fh		;5ca8   ; ocho vueltas por dibujo
	ld l,a			;5caa
	ld h,000h		;5cab
	ld bc,05c4ah		;5cad   ; dibujos de 13
	add hl,bc			;5cb0
	ld a,(hl)			;5cb1
	pop hl			;5cb2
	ld bc,0000dh		;5cb3   ; el dibujo
	add hl,bc			;5cb6
	ld (hl),a			;5cb7
	ret			;5cb8
mueve_especie_16:		; Tambien la 17. Recta por el suelo (16) o por el techo (17), disparando segun el nivel
	push hl			;5cb9
	inc hl			;5cba
	inc hl			;5cbb
	ld a,(hl)			;5cbc
	cp 010h		;5cbd   ; 16
	jp nz,es_la_del_techo		;5cbf   ; es la 17
	ld a,001h		;5cc2
	jp avanza_16		;5cc4
es_la_del_techo:
	xor a			;5cc7
avanza_16:
	ld l,a			;5cc8
	ld a,0feh		;5cc9   ; dos puntos a la izquierda
	ld (0e30ah),a		;5ccb   ; lo que se mueve en x: 0xFE
	ld a,(0e30dh)		;5cce   ; el nivel del enemigo
	dec a			;5cd1   ; solo el nivel 1
	jp nz,otros_niveles		;5cd2   ; 0, 2 o 3
	ld a,e			;5cd5
	sub 040h		;5cd6   ; vueltas 64 a 70: siete disparos en abanico
	cp 007h		;5cd8
	jp nc,dibuja_16		;5cda   ; no dispara
	inc l			;5cdd
	dec l			;5cde   ; por el suelo o por el techo
	jp z,abanico_desde_abajo		;5cdf
	ld a,e			;5ce2
	sub 033h		;5ce3   ; del techo hacia abajo
	and 00fh		;5ce5   ; dando la vuelta: 14, 15, 0, 1...
	inc a			;5ce7
	jp apunta_abanico		;5ce8
abanico_desde_abajo:
	ld a,e			;5ceb
	sub 03ah		;5cec   ; de la 6 a la 12
apunta_abanico:
	ld (0e30ch),a		;5cee   ; guarda si dispara, y como
	jp dibuja_16		;5cf1
otros_niveles:
	ld a,e			;5cf4
	and 00fh		;5cf5   ; uno cada dieciseis vueltas
	jp nz,dibuja_16		;5cf7   ; esta vez no
	ld a,(0e30dh)		;5cfa   ; el nivel del enemigo
	or a			;5cfd   ; mira si es cero
	jp z,nivel_cero		;5cfe   ; nivel 0
	inc l			;5d01
	dec l			;5d02
	jp z,desde_el_suelo		;5d03
	ld hl,0008fh		;5d06   ; niveles 2 y 3: el tercer dibujo de disparo, hacia abajo a la izquierda...
	jp dibujo_grande		;5d09
desde_el_suelo:
	ld hl,0008bh		;5d0c   ; ...o hacia arriba a la izquierda
dibujo_grande:
	ld a,l			;5d0f
	jp apunta_disparo_16		;5d10
nivel_cero:
	ld a,l			;5d13
	add a,a			;5d14   ; 0x12 o 0x14: una de ocho, hacia abajo o hacia arriba
	add a,012h		;5d15
apunta_disparo_16:
	ld (0e30ch),a		;5d17   ; guarda si dispara, y como
dibuja_16:
	ld a,(0e30ch)		;5d1a   ; si dispara, y como
	or a			;5d1d   ; mira si es cero
	jp z,parpadea_16		;5d1e   ; al disparar, el dibujo del fogonazo
	ld a,088h		;5d21   ; el fogonazo
	jp pinta_16		;5d23
parpadea_16:
	ld a,e			;5d26
	and 001h		;5d27   ; y si no, alternando los dos
	jp z,otro_dibujo_16		;5d29
	ld a,088h		;5d2c
	jp pinta_16		;5d2e
otro_dibujo_16:
	ld a,070h		;5d31
pinta_16:
	pop hl			;5d33
	ld bc,0000dh		;5d34   ; el dibujo
	add hl,bc			;5d37
	ld (hl),a			;5d38
	ret			;5d39
mueve_especie_15:		; Circulos que van avanzando
	ld a,e			;5d3a
	push af			;5d3b
	and 01fh		;5d3c   ; una vuelta de cada dos gira mas
	ld e,000h		;5d3e
	ld (0e3efh),hl		;5d40   ; guarda el enemigo
	call giro_y		;5d43   ; lo que sube o baja
	pop af			;5d46
	push af			;5d47
	and 002h		;5d48   ; dos dibujos, dos vueltas cada uno
	jp z,otro_dibujo_15		;5d4a
	ld a,08ch		;5d4d   ; uno...
	jp pinta_15		;5d4f
otro_dibujo_15:
	ld a,090h		;5d52   ; ...y otro
pinta_15:
	ld hl,(0e3efh)		;5d54   ; el enemigo
	ex de,hl			;5d57
	ld hl,0000dh		;5d58   ; el dibujo
	add hl,de			;5d5b
	ld (hl),a			;5d5c
	pop af			;5d5d
	and 001h		;5d5e   ; la mitad de las vueltas, quieta en x
	ret z			;5d60   ; una vuelta si y otra no
	ld hl,00004h		;5d61   ; un dato suyo
	add hl,de			;5d64
	inc (hl)			;5d65   ; su propia cuenta del giro
	ld a,(hl)			;5d66
	dec a			;5d67
	and 01fh		;5d68   ; 32 pasos por circulo
	ld e,000h		;5d6a   ; el circulo entero
	push af			;5d6c
	call giro_x		;5d6d   ; lo que avanza en x
	pop af			;5d70
	and 00fh		;5d71
	cp 00dh		;5d73   ; los tres ultimos pasos del circulo...
	jp c,dispara_15		;5d75
	ld hl,0e30ah		;5d78   ; lo que se mueve en x
	dec (hl)			;5d7b   ; ...se dejan ir a la izquierda
dispara_15:
	cp 008h		;5d7c   ; al octavo paso
	ret nz			;5d7e   ; no es el paso
	ld a,(0e30dh)		;5d7f   ; el nivel del enemigo
	or a			;5d82   ; mira si es cero
	ret z			;5d83   ; el nivel 0 no dispara
	ld a,053h		;5d84   ; el segundo dibujo de disparo
	ld (0e30ch),a		;5d86   ; si dispara, y como: 0x53
	ret			;5d89

; ----------------------------------------------------------------------
; DATOS dibujos_de_14: Los ocho del giro
;   0x5d8a..0x5d92  (8 bytes)
DATA_dibujos_de_14:
	defb 0b0h,068h,0b8h,0bch,05ch,060h,064h,0b4h	; 5d8a  .h..\`d.

; ======================================================================
; CODIGO 0x5d92..0x5e51  (191 bytes)
; ======================================================================


mueve_especie_14:		; Se pone a dar vueltas alrededor del jugador y le sigue
	ld a,e			;5d92
	ex de,hl			;5d93
	ld c,e			;5d94
	ld b,d			;5d95
	cp 040h		;5d96   ; aun no ha llegado a el
	jp c,se_acerca_14		;5d98
	push bc			;5d9b
	and 01fh		;5d9c   ; 32 pasos por circulo
	ld e,000h		;5d9e
	push af			;5da0
	call giro_x		;5da1   ; el circulo, en x
	pop af			;5da4
	ld e,000h		;5da5
	push af			;5da7
	call giro_y		;5da8   ; y en y
	ld a,(0e30dh)		;5dab   ; el nivel del enemigo
	ld b,a			;5dae
	ld hl,00040h		;5daf   ; un disparo cada 32 vueltas; con nivel 2, cada 16
	call divide_por_dos		;5db2   ; HL partido por dos B veces
	dec l			;5db5
	pop de			;5db6
	ld e,d			;5db7
	ld a,e			;5db8
	and l			;5db9   ; no toca
	jp nz,sigue_al_jugador		;5dba   ; esta vez no
	ld a,015h		;5dbd   ; a cualquier direccion
	ld (0e30ch),a		;5dbf   ; si dispara, y como: 0x15
sigue_al_jugador:
	ld a,e			;5dc2
	add a,040h		;5dc3   ; la cuenta sigue por encima de 64
	pop bc			;5dc5
	ld hl,00006h		;5dc6   ; las vueltas que lleva
	add hl,bc			;5dc9
	ld (hl),a			;5dca
	ld a,(0e39ah)		;5dcb   ; la x del jugador
	sub 038h		;5dce   ; si el jugador no esta en los bordes...
	cp 081h		;5dd0
	jp nc,dibuja_14		;5dd2   ; esta en un borde: no le sigue
	ld hl,00004h		;5dd5   ; un dato suyo
	add hl,bc			;5dd8
	ld a,(0e39ah)		;5dd9   ; la x del jugador
	sub (hl)			;5ddc   ; ...copia lo que se haya movido en x
	ld hl,0e30ah		;5ddd   ; lo que se mueve en x
	add a,(hl)			;5de0
	ld (0e30ah),a		;5de1   ; guarda lo que se mueve en x
	ld hl,00004h		;5de4   ; un dato suyo
	add hl,bc			;5de7
	ld a,(0e39ah)		;5de8   ; la x del jugador
	ld (hl),a			;5deb
dibuja_14:
	push bc			;5dec
	ld a,e			;5ded
	rrca			;5dee   ; entre 4
	rrca			;5def
	and 03fh		;5df0   ; cuatro vueltas por dibujo
	ld l,a			;5df2
	ld h,000h		;5df3
	ld bc,05d8ah		;5df5   ; los ocho del giro
	add hl,bc			;5df8
	ld a,(hl)			;5df9
	pop bc			;5dfa
	ld hl,0000dh		;5dfb   ; el dibujo
	add hl,bc			;5dfe
	ld (hl),a			;5dff
	ret			;5e00
se_acerca_14:
	ld e,c			;5e01
	ld d,b			;5e02
	ld hl,00007h		;5e03   ; la x
	add hl,de			;5e06
	ld a,(hl)			;5e07
	cp 071h		;5e08   ; a menos de 0x71 ya se queda
	jp c,empieza_a_girar		;5e0a   ; ya esta cerca del centro
	ld hl,00007h		;5e0d   ; la x
	add hl,de			;5e10
	ld a,(hl)			;5e11
	ld hl,0e39ah		;5e12   ; la x del jugador
	sub (hl)			;5e15
	cp 039h		;5e16   ; o a menos de 57 puntos del jugador
	jp c,empieza_a_girar		;5e18   ; ya tiene al jugador delante
	ld a,0fch		;5e1b   ; si no, cuatro puntos a la izquierda
	ld (0e30ah),a		;5e1d   ; lo que se mueve en x: 0xFC
	ld hl,0000dh		;5e20   ; el dibujo
	add hl,de			;5e23
	ld (hl),0b8h		;5e24   ; el dibujo de llegar
	ret			;5e26
empieza_a_girar:
	ld a,(0e39ah)		;5e27   ; la x del jugador
	sub 038h		;5e2a   ; entre 56 y 184
	cp 081h		;5e2c   ; que quepa el circulo
	jp nc,centro_propio		;5e2e   ; esta en un borde
	ld a,(0e39ah)		;5e31   ; la x del jugador
	jp apunta_centro		;5e34
centro_propio:
	ld hl,00007h		;5e37   ; la x
	add hl,de			;5e3a
	ld a,(hl)			;5e3b
	sub 038h		;5e3c   ; el centro, 56 puntos a su izquierda
apunta_centro:
	ld hl,00004h		;5e3e   ; un dato suyo
	add hl,de			;5e41
	ld (hl),a			;5e42
	add a,038h		;5e43   ; el circulo empieza a 56 puntos de su centro
	ld hl,00007h		;5e45   ; la x
	add hl,de			;5e48
	ld (hl),a			;5e49
	ld hl,00006h		;5e4a   ; las vueltas que lleva
	add hl,de			;5e4d
	ld (hl),03fh		;5e4e   ; a la vuelta 64: a girar
	ret			;5e50

; ----------------------------------------------------------------------
; DATOS dibujos_de_5: Los ocho del giro
;   0x5e51..0x5e59  (8 bytes)
DATA_dibujos_de_5:
	defb 0b0h,068h,0b8h,0bch,05ch,060h,064h,0b4h	; 5e51  .h..\`d.

; ======================================================================
; CODIGO 0x5e59..0x5e9f  (70 bytes)
; ======================================================================


mueve_especie_5:		; Circulos pequenos que avanzan
	ld a,e			;5e59
	and 01fh		;5e5a   ; 32 vueltas por circulo
	ld e,001h		;5e5c   ; a la mitad de tamano
	push af			;5e5e
	ld (0e3f1h),hl		;5e5f   ; guarda el enemigo
	call giro_x		;5e62   ; el paso A de un circulo de 32, en x
	pop af			;5e65
	ld e,001h		;5e66
	push af			;5e68
	call giro_y		;5e69   ; el paso A de un circulo de 32, en y
	pop af			;5e6c
	push af			;5e6d
	sub 00bh		;5e6e   ; los pasos 11 a 14...
	cp 004h		;5e70
	jp nc,dibuja_5		;5e72   ; los demas pasos
	ld a,(0e30ah)		;5e75   ; lo que se mueve en x
	sub 004h		;5e78   ; ...cuatro puntos mas a la izquierda
	ld (0e30ah),a		;5e7a   ; guarda lo que se mueve en x
	ld a,(0e30dh)		;5e7d   ; el nivel del enemigo
	or a			;5e80   ; mira si es cero
	jp z,dibuja_5		;5e81   ; el nivel 0 no dispara
	ld a,015h		;5e84   ; a cualquier direccion
	ld (0e30ch),a		;5e86   ; si dispara, y como: 0x15
dibuja_5:
	pop af			;5e89
	rrca			;5e8a   ; entre 4
	rrca			;5e8b
	and 03fh		;5e8c   ; cuatro vueltas por dibujo
	ld l,a			;5e8e
	ld h,000h		;5e8f
	ld bc,05e51h		;5e91   ; los ocho del giro
	add hl,bc			;5e94
	ld a,(hl)			;5e95
	ld hl,(0e3f1h)		;5e96   ; el enemigo
	ld bc,0000dh		;5e99   ; el dibujo
	add hl,bc			;5e9c
	ld (hl),a			;5e9d
	ret			;5e9e

; ----------------------------------------------------------------------
; DATOS seno_x: Lo que avanza en x en cada paso del circulo
;   0x5e9f..0x5eaf  (16 bytes)
DATA_seno_x:
	defb 001h,003h,005h,007h,009h,00ah,00ah,00bh,00bh,00ah,00ah,009h,007h,005h,003h,001h	; 5e9f  ................

; ----------------------------------------------------------------------
; DATOS seno_y: Lo que avanza en y
;   0x5eaf..0x5ebf  (16 bytes)
DATA_seno_y:
	defb 00bh,00ah,00ah,009h,007h,005h,003h,001h,001h,003h,005h,007h,009h,00ah,00ah,00bh	; 5eaf  ................

; ======================================================================
; CODIGO 0x5ebf..0x5eff  (64 bytes)
; ======================================================================


giro_x:		; El paso A de un circulo de 32, en x; E veces a la mitad
	push af			;5ebf
	and 00fh		;5ec0   ; dieciseis pasos por media vuelta
	ld l,a			;5ec2
	ld h,000h		;5ec3
	ld bc,05e9fh		;5ec5   ; lo que avanza en x en cada paso del circulo
	add hl,bc			;5ec8
	ld a,(hl)			;5ec9
	ld b,e			;5eca
	call divide_a		;5ecb   ; A partido por dos, B veces
	ld (0e30ah),a		;5ece   ; guarda lo que se mueve en x
	pop af			;5ed1
	and 010h		;5ed2   ; la segunda media...
	ret nz			;5ed4   ; la segunda media, tal cual
	ld a,(0e30ah)		;5ed5   ; lo que se mueve en x
	cpl			;5ed8   ; ...al contrario
	inc a			;5ed9
	ld (0e30ah),a		;5eda   ; guarda lo que se mueve en x
	ret			;5edd
giro_y:		; El paso A de un circulo de 32, en y; E veces a la mitad
	push af			;5ede
	and 00fh		;5edf
	ld l,a			;5ee1
	ld h,000h		;5ee2
	ld bc,05eafh		;5ee4   ; lo que avanza en y
	add hl,bc			;5ee7
	ld a,(hl)			;5ee8
	ld b,e			;5ee9
	call divide_a		;5eea   ; A partido por dos, B veces
	ld (0e30bh),a		;5eed   ; guarda lo que se mueve en y
	pop af			;5ef0
	sub 008h		;5ef1   ; los pasos 8 a 23 suben
	cp 010h		;5ef3
	ret nc			;5ef5   ; los demas, tal cual
	ld a,(0e30bh)		;5ef6   ; lo que se mueve en y
	cpl			;5ef9   ; cambia el signo
	inc a			;5efa
	ld (0e30bh),a		;5efb   ; guarda lo que se mueve en y
	ret			;5efe

; ----------------------------------------------------------------------
; DATOS temblor_x: La especie 6, dando vueltas sin moverse del sitio
;   0x5eff..0x5f0f  (16 bytes)
DATA_temblor_x:
	defb 000h,0f9h,0f7h,0f4h,0f4h,0f7h,0f9h,000h,000h,007h,009h,00ch,00ch,009h,007h,000h	; 5eff  ................

; ----------------------------------------------------------------------
; DATOS temblor_y
;   0x5f0f..0x5f1f  (16 bytes)
DATA_temblor_y:
	defb 00bh,009h,006h,002h,0feh,0fah,0f7h,0f5h,0f5h,0f7h,0fah,0feh,002h,006h,009h,00bh	; 5f0f  ................

; ======================================================================
; CODIGO 0x5f1f..0x5f96  (119 bytes)
; ======================================================================


mueve_especie_6:		; Da vueltas en el sitio y sale disparada a la izquierda
	ld a,e			;5f1f
	push hl			;5f20
	cp 055h		;5f21   ; 85 vueltas
	jp c,espera_6		;5f23   ; aun no sale
	ld a,0f8h		;5f26   ; ocho puntos por vuelta
	ld (0e30ah),a		;5f28   ; lo que se mueve en x: 0xF8
	inc hl			;5f2b
	inc hl			;5f2c
	inc hl			;5f2d
	inc hl			;5f2e
	ld a,(hl)			;5f2f
	ld (0e30bh),a		;5f30   ; guarda lo que se mueve en y
	ld a,(0e30dh)		;5f33   ; el nivel del enemigo
	ld b,a			;5f36
	ld hl,0000fh		;5f37   ; dispara cada 16, 8, 4 o 2 vueltas segun el nivel
	call divide_por_dos		;5f3a   ; HL partido por dos B veces
	ld a,e			;5f3d
	and l			;5f3e
	jp nz,dibuja_6		;5f3f   ; esta vez no
	ld a,015h		;5f42   ; a cualquier direccion
	ld (0e30ch),a		;5f44   ; si dispara, y como: 0x15
	jp dibuja_6		;5f47
espera_6:
	ld a,e			;5f4a
	cp 054h		;5f4b   ; la ultima antes de salir
	jp nz,gira_6		;5f4d   ; todavia no se decide
	inc hl			;5f50
	inc hl			;5f51
	inc hl			;5f52
	inc hl			;5f53
	ld a,(0e39bh)		;5f54   ; la y del jugador
	cp 040h		;5f57   ; el jugador esta por encima de 0x40
	jp nc,jugador_debajo_6		;5f59   ; no
	ld a,001h		;5f5c
	jp apunta_caida_6		;5f5e
jugador_debajo_6:
	xor a			;5f61
apunta_caida_6:
	cpl			;5f62   ; saldra subiendo dos puntos por vuelta, o recta
	inc a			;5f63
	add a,a			;5f64
	ld (hl),a			;5f65
gira_6:
	ld a,e			;5f66
	and 00fh		;5f67   ; dieciseis pasos por giro
	ld l,a			;5f69
	ld h,000h		;5f6a
	ld bc,05effh		;5f6c   ; la especie 6, dando vueltas sin moverse del sitio
	add hl,bc			;5f6f
	ld a,(hl)			;5f70
	ld (0e30ah),a		;5f71   ; guarda lo que se mueve en x
	ld a,e			;5f74
	and 00fh		;5f75
	ld l,a			;5f77
	ld h,000h		;5f78
	ld bc,05f0fh		;5f7a   ; temblor y
	add hl,bc			;5f7d
	ld a,(hl)			;5f7e
	ld (0e30bh),a		;5f7f   ; guarda lo que se mueve en y
dibuja_6:
	ld a,e			;5f82
	and 001h		;5f83
	jp z,otro_dibujo_6		;5f85
	ld a,08ch		;5f88   ; uno...
	jp pinta_6		;5f8a
otro_dibujo_6:
	ld a,090h		;5f8d   ; ...y otro
pinta_6:
	pop hl			;5f8f
	ld bc,0000dh		;5f90   ; el dibujo
	add hl,bc			;5f93
	ld (hl),a			;5f94
	ret			;5f95

; ----------------------------------------------------------------------
; DATOS girados_de: Los siete dibujos que se dan la vuelta de lado
;   0x5f96..0x5fa4  (14 bytes)
DATA_girados_de:
	defw 0a9c0h,0a9e0h,0aa40h,0aac0h,0a8c0h,0a8e0h,0a900h	; 5f96

; ----------------------------------------------------------------------
; DATOS girados_a: Y donde se dejan
;   0x5fa4..0x5fb2  (14 bytes)
DATA_girados_a:
	defw 0e6f6h,0e716h,0e736h,0e796h,0e836h,0e856h,0e876h	; 5fa4

; ----------------------------------------------------------------------
; DATOS volcados_de: Los siete que se ponen boca abajo
;   0x5fb2..0x5fc0  (14 bytes)
DATA_volcados_de:
	defw 0aa80h,0aaa0h,0aae0h,0aa20h,0aa40h,0e736h,0a900h	; 5fb2

; ----------------------------------------------------------------------
; DATOS volcados_a: Y donde se dejan
;   0x5fc0..0x5fce  (14 bytes)
DATA_volcados_a:
	defw 0e756h,0e776h,0e7b6h,0e7d6h,0e7f6h,0e816h,0e896h	; 5fc0

; ----------------------------------------------------------------------
; DATOS piernas_por_direccion: El tercer sprite del robot, segun hacia donde
;   va (como en un teclado numerico)
;   0x5fce..0x5fd8  (10 bytes)
DATA_piernas_por_direccion:
	defb 010h,00ch,00ch,010h,00ch,010h,014h,00ch,008h,014h	; 5fce  ..........

; ----------------------------------------------------------------------
; DATOS dibujos_de_explosion
;   0x5fd8..0x5fda  (2 bytes)
DATA_dibujos_de_explosion:
	defb 028h,02ch	; 5fd8

; ======================================================================
; CODIGO 0x5fda..0x60c2  (232 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== DISPAROS Y FONDO, CON CARACTERES =====
; ----------------------------------------------------------------------
pinta_caracter:		; El caracter C en el punto A, E (a multiplos de ocho)
	ld l,a			;5fda
	ld h,000h		;5fdb
	ld b,003h		;5fdd
	push bc			;5fdf
	call divide_por_dos		;5fe0   ; entre ocho
	push hl			;5fe3
	ld a,e			;5fe4
	and 0f8h		;5fe5   ; la fila por 32
	ld l,a			;5fe7
	ld h,000h		;5fe8
	add hl,hl			;5fea   ; por 4
	add hl,hl			;5feb
	pop de			;5fec
	add hl,de			;5fed
	ld bc,01800h		;5fee   ; el mapa
	add hl,bc			;5ff1
	pop de			;5ff2
	ld a,h			;5ff3
	cp 01bh		;5ff4   ; por debajo de la fila 24 no se escribe
	ret nc			;5ff6   ; fuera de la pantalla
	call escribe_vram		;5ff7   ; E, en la direccion HL de la VRAM
	ret			;5ffa
devuelve_fondo:		; El caracter de fondo que habia en el punto A, E
	ld l,a			;5ffb
	ld h,000h		;5ffc
	ld b,003h		;5ffe
	call divide_por_dos		;6000   ; entre ocho
	push hl			;6003
	ld a,e			;6004
	and 0f8h		;6005   ; de ocho en ocho
	ld l,a			;6007
	ld h,000h		;6008   ; la fila por 32
	add hl,hl			;600a   ; por 4
	add hl,hl			;600b
	pop de			;600c
	add hl,de			;600d
	ld bc,01800h		;600e   ; el mapa
	add hl,bc			;6011
	ld a,h			;6012
	cp 01bh		;6013   ; fuera de la pantalla
	ret nc			;6015   ; fuera de la pantalla
	push hl			;6016
	ld a,h			;6017
	and 003h		;6018   ; la misma casilla...
	ld h,a			;601a
	ld bc,0e3f6h		;601b   ; ...en la copia del fondo que hay en memoria
	add hl,bc			;601e
	ld e,(hl)			;601f
	pop hl			;6020
	call escribe_vram		;6021   ; E, en la direccion HL de la VRAM
	ret			;6024
pinta_bomba:		; Dos por dos caracteres, desde el 0x50
	ld a,001h		;6025   ; hay que borrarla despues
	ld (0e2edh),a		;6027   ; si el arma grande esta pintada: 1
	ld c,050h		;602a   ; 0x50
	ld l,000h		;602c
	ld a,(0e2f2h)		;602e   ; la y de la bomba
	ld (0e2f4h),a		;6031   ; guarda la y donde esta pintada la bomba
	ld e,a			;6034
bomba_fila:
	ld a,l			;6035
	cp 002h		;6036   ; dos filas
	ret nc			;6038   ; ya estan las dos
	push hl			;6039
	ld l,000h		;603a
	ld a,(0e2f1h)		;603c   ; la x de la bomba
	ld (0e2f3h),a		;603f   ; guarda la x donde esta pintada la bomba
	ld (0e8b7h),a		;6042   ; guarda la x del caracter
bomba_caracter:
	ld a,l			;6045
	cp 002h		;6046   ; dos columnas
	jp nc,bomba_fila_siguiente		;6048
	push hl			;604b
	ld a,(0e8b7h)		;604c   ; la x del caracter
	ld (0e8b7h),a		;604f   ; guarda la x del caracter
	ld hl,0e8b6h		;6052   ; el caracter de la bomba
	ld (hl),c			;6055
	ld hl,0e8b8h		;6056   ; la y del caracter
	ld (hl),e			;6059
	call pinta_caracter		;605a   ; el caracter C en el punto A, E (a multiplos de ocho)
	pop hl			;605d
	inc l			;605e
	ld a,(0e8b6h)		;605f   ; el caracter de la bomba
	ld c,a			;6062   ; el caracter siguiente
	inc c			;6063
	ld a,(0e8b7h)		;6064   ; la x del caracter
	add a,008h		;6067
	ld (0e8b7h),a		;6069   ; guarda la x del caracter
	ld a,(0e8b8h)		;606c   ; la y del caracter
	ld e,a			;606f
	jp bomba_caracter		;6070   ; y otra vuelta
bomba_fila_siguiente:
	pop hl			;6073
	inc l			;6074
	ld a,e			;6075
	add a,008h		;6076
	ld e,a			;6078
	jp bomba_fila		;6079   ; y otra vuelta
borra_bomba:
	ld a,(0e2edh)		;607c   ; si el arma grande esta pintada
	or a			;607f   ; mira si es cero
	ret z			;6080   ; no esta pintada
	ld l,000h		;6081
	ld a,(0e2f4h)		;6083   ; la y donde esta pintada la bomba
	ld e,a			;6086
borra_bomba_fila:
	ld a,l			;6087
	cp 002h		;6088   ; dos filas
	ret nc			;608a   ; ya estan las dos
	push hl			;608b
	ld l,000h		;608c
	ld a,(0e2f3h)		;608e   ; la x donde esta pintada la bomba
	ld (0e8b9h),a		;6091   ; guarda la x que se borra
borra_bomba_caracter:
	ld a,l			;6094
	cp 002h		;6095   ; dos columnas
	jp nc,borra_bomba_siguiente		;6097
	push hl			;609a
	ld a,(0e8b9h)		;609b   ; la x que se borra
	ld (0e8b9h),a		;609e   ; guarda la x que se borra
	ld hl,0e8bah		;60a1   ; la y que se borra
	ld (hl),e			;60a4
	call devuelve_fondo		;60a5   ; el caracter de fondo que habia en el punto A, E
	pop hl			;60a8
	inc l			;60a9
	ld a,(0e8b9h)		;60aa   ; la x que se borra
	add a,008h		;60ad
	ld (0e8b9h),a		;60af   ; guarda la x que se borra
	ld a,(0e8bah)		;60b2   ; la y que se borra
	ld e,a			;60b5
	jp borra_bomba_caracter		;60b6   ; y otra vuelta
borra_bomba_siguiente:
	pop hl			;60b9
	inc l			;60ba
	ld a,e			;60bb
	add a,008h		;60bc
	ld e,a			;60be
	jp borra_bomba_fila		;60bf   ; y otra vuelta

; ----------------------------------------------------------------------
; DATOS forma_del_estallido: Seis por seis, sin las esquinas
;   0x60c2..0x60e6  (36 bytes)
DATA_forma_del_estallido:
	defb 000h,000h,001h,001h,000h,000h	; 60c2
	defb 000h,001h,001h,001h,001h,000h	; 60c8
	defb 001h,001h,001h,001h,001h,001h	; 60ce
	defb 001h,001h,001h,001h,001h,001h	; 60d4
	defb 000h,001h,001h,001h,001h,000h	; 60da
	defb 000h,000h,001h,001h,000h,000h	; 60e0

; ======================================================================
; CODIGO 0x60e6..0x63f5  (783 bytes)
; ======================================================================


pinta_estallido:
	ld a,001h		;60e6   ; hay que borrarlo despues
	ld (0e2edh),a		;60e8   ; si el arma grande esta pintada: 1
	ld a,(0e2f5h)		;60eb   ; el color del estallido
	ld c,a			;60ee
	ld e,054h		;60ef   ; el caracter 0x54: un punto redondo
	ld hl,0a898h		;60f1   ; caracter del estallido
	call carga_caracteres		;60f4   ; lo carga del color que toque
	ld l,000h		;60f7
	ld a,l			;60f9
	ld (0e8bbh),a		;60fa   ; guarda la fila del estallido
	ld a,(0e2f2h)		;60fd   ; la y de la bomba
	ld (0e2f4h),a		;6100   ; guarda la y donde esta pintada la bomba
	sub 010h		;6103   ; dieciseis puntos por encima de la bomba
	ld (0e8bdh),a		;6105   ; guarda la y del estallido
estallido_fila:
	ld a,l			;6108
	cp 006h		;6109   ; seis filas
	ret nc			;610b   ; ya estan las seis
	ld e,000h		;610c
	ld a,(0e2f1h)		;610e   ; la x de la bomba
	ld (0e2f3h),a		;6111   ; guarda la x donde esta pintada la bomba
	ld (0e8bch),a		;6114   ; guarda la x del estallido
	push hl			;6117
estallido_caracter:
	ld a,e			;6118
	cp 006h		;6119   ; seis columnas
	jp nc,estallido_fila_siguiente		;611b
	ld hl,(0e8bbh)		;611e   ; la fila del estallido
	ld h,000h		;6121
	add hl,hl			;6123
	ld c,l			;6124
	ld b,h			;6125
	add hl,hl			;6126   ; por seis
	add hl,bc			;6127
	ld c,e			;6128
	ld b,000h		;6129
	add hl,bc			;612b
	ld bc,060c2h		;612c   ; la forma
	add hl,bc			;612f
	push de			;6130
	ld a,(hl)			;6131
	or a			;6132
	jp z,estallido_siguiente		;6133   ; las esquinas no
	ld a,(0e8bdh)		;6136   ; la y del estallido
	ld e,a			;6139
	ld a,(0e8bch)		;613a   ; la x del estallido
	ld c,054h		;613d   ; siempre el mismo caracter
	call pinta_caracter		;613f   ; el caracter C en el punto A, E (a multiplos de ocho)
estallido_siguiente:
	pop de			;6142
	inc e			;6143
	ld a,(0e8bch)		;6144   ; la x del estallido
	add a,008h		;6147
	ld (0e8bch),a		;6149   ; guarda la x del estallido
	jp estallido_caracter		;614c   ; y otra vuelta
estallido_fila_siguiente:
	pop hl			;614f
	inc l			;6150
	ld a,l			;6151
	ld (0e8bbh),a		;6152   ; guarda la fila del estallido
	ld a,(0e8bdh)		;6155   ; la y del estallido
	add a,008h		;6158
	ld (0e8bdh),a		;615a   ; guarda la y del estallido
	jp estallido_fila		;615d   ; y otra vuelta
borra_estallido:
	ld a,(0e2edh)		;6160   ; si el arma grande esta pintada
	or a			;6163   ; mira si es cero
	ret z			;6164   ; no esta pintado
	ld l,000h		;6165
	ld a,(0e2f4h)		;6167   ; la y donde esta pintada la bomba
	sub 010h		;616a   ; dieciseis puntos por encima
	ld e,a			;616c
borra_estallido_fila:
	ld a,l			;616d
	cp 006h		;616e
	ret nc			;6170   ; ya estan las seis
	push hl			;6171
	ld l,000h		;6172
	ld a,(0e2f3h)		;6174   ; la x donde esta pintada la bomba
	ld (0e8beh),a		;6177   ; guarda la x que se borra
borra_estallido_caracter:
	ld a,l			;617a
	cp 006h		;617b
	jp nc,borra_estallido_siguiente		;617d
	push hl			;6180
	ld a,(0e8beh)		;6181   ; la x que se borra
	ld (0e8beh),a		;6184   ; guarda la x que se borra
	ld hl,0e8bfh		;6187   ; la y que se borra
	ld (hl),e			;618a
	call devuelve_fondo		;618b   ; el caracter de fondo que habia en el punto A, E
	pop hl			;618e
	inc l			;618f
	ld a,(0e8beh)		;6190   ; la x que se borra
	add a,008h		;6193
	ld (0e8beh),a		;6195   ; guarda la x que se borra
	ld a,(0e8bfh)		;6198   ; la y que se borra
	ld e,a			;619b
	jp borra_estallido_caracter		;619c   ; y otra vuelta
borra_estallido_siguiente:
	pop hl			;619f
	inc l			;61a0
	ld a,e			;61a1
	add a,008h		;61a2
	ld e,a			;61a4
	jp borra_estallido_fila		;61a5   ; y otra vuelta

; ----------------------------------------------------------------------
; ===== EL PAISAJE =====
; Treinta y seis caracteres por ronda: seis filas de seis, que se repiten a lo ancho. Las filas 16 a 21 de la pantalla son el suelo. Cada una corre a su paso: la 16, un caracter cada ocho vueltas; la 17 y la 18, cada cuatro; las tres ultimas, cada dos.
; ----------------------------------------------------------------------
pinta_suelo:		; El fondo entero, y encima el suelo
	ld bc,00200h		;61a8   ; las estrellas y la zona del suelo
	ld de,01800h		;61ab
	ld hl,0e3f6h		;61ae   ; el mapa de fondo, 24 filas de 32
	call copia_a_vram		;61b1   ; BC bytes de HL (memoria) a DE (VRAM)
	ld hl,00200h		;61b4   ; la fila 16
	ld a,004h		;61b7   ; empieza a contar en 4 para que cuadre con lo que ira entrando
suelo_columna:
	cp 024h		;61b9   ; 32 columnas
	ret nc			;61bb   ; ya estan las 32
	ld b,006h		;61bc   ; seis y vuelta a empezar
	push af			;61be
	ld (0e8c1h),hl		;61bf   ; guarda la casilla del horizonte
	call divide		;61c2   ; A entre B: el cociente en A y el resto en B
	ld a,b			;61c5
	ld (0e8c0h),a		;61c6   ; guarda la columna dentro del dibujo de seis
	push af			;61c9
	sub 07ch		;61ca   ; 0x84: la primera fila del dibujo
	ld e,a			;61cc
	ld hl,(0e8c1h)		;61cd   ; la casilla del horizonte
	ld (0e8c1h),hl		;61d0   ; guarda la casilla del horizonte
	call pon_en_fondo		;61d3   ; el caracter E en la casilla HL, en la pantalla y en la copia
	pop af			;61d6
	push af			;61d7
	sub 076h		;61d8   ; 0x8A: la segunda
	ld e,a			;61da
	ld hl,(0e8c1h)		;61db   ; la casilla del horizonte
	ld (0e8c1h),hl		;61de   ; guarda la casilla del horizonte
	ld bc,00020h		;61e1   ; una fila mas abajo
	add hl,bc			;61e4
	call pon_en_fondo		;61e5   ; el caracter E en la casilla HL, en la pantalla y en la copia
	pop af			;61e8
	push af			;61e9
	sub 070h		;61ea   ; 0x90
	ld e,a			;61ec
	ld hl,(0e8c1h)		;61ed   ; la casilla del horizonte
	ld (0e8c1h),hl		;61f0   ; guarda la casilla del horizonte
	ld bc,00040h		;61f3   ; la fila 18
	add hl,bc			;61f6
	call pon_en_fondo		;61f7   ; el caracter E en la casilla HL, en la pantalla y en la copia
	pop af			;61fa
	push af			;61fb
	sub 06ah		;61fc   ; 0x96
	ld e,a			;61fe
	ld hl,(0e8c1h)		;61ff   ; la casilla del horizonte
	ld (0e8c1h),hl		;6202   ; guarda la casilla del horizonte
	ld bc,00060h		;6205   ; la fila 19
	add hl,bc			;6208
	call pon_en_fondo		;6209   ; el caracter E en la casilla HL, en la pantalla y en la copia
	pop af			;620c
	push af			;620d
	sub 064h		;620e   ; 0x9C
	ld e,a			;6210
	ld hl,(0e8c1h)		;6211   ; la casilla del horizonte
	ld (0e8c1h),hl		;6214   ; guarda la casilla del horizonte
	ld bc,00080h		;6217   ; la fila 20
	add hl,bc			;621a
	call pon_en_fondo		;621b   ; el caracter E en la casilla HL, en la pantalla y en la copia
	pop af			;621e
	sub 05eh		;621f   ; 0xA2: la sexta
	ld e,a			;6221
	ld hl,(0e8c1h)		;6222   ; la casilla del horizonte
	ld (0e8c1h),hl		;6225   ; guarda la casilla del horizonte
	ld bc,000a0h		;6228   ; la fila 21
	add hl,bc			;622b
	call pon_en_fondo		;622c   ; el caracter E en la casilla HL, en la pantalla y en la copia
	ld a,(0e3f5h)		;622f   ; si la ronda tiene techo (la 5 y la 8)
	or a			;6232   ; mira si es cero
	jp z,suelo_columna_siguiente		;6233   ; sin techo
	ld a,(0e8c0h)		;6236   ; la columna dentro del dibujo de seis
	push af			;6239
	sub 076h		;623a   ; la segunda fila del dibujo, arriba del todo
	ld e,a			;623c
	ld hl,(0e8c1h)		;623d   ; la casilla del horizonte
	ld (0e8c1h),hl		;6240   ; guarda la casilla del horizonte
	dec h			;6243   ; 512 menos: la fila 0
	dec h			;6244
	call pon_en_fondo		;6245   ; el caracter E en la casilla HL, en la pantalla y en la copia
	pop af			;6248
	push af			;6249
	sub 070h		;624a   ; la tercera, en la fila 1
	ld e,a			;624c
	ld hl,(0e8c1h)		;624d   ; la casilla del horizonte
	ld (0e8c1h),hl		;6250   ; guarda la casilla del horizonte
	ld bc,0fe20h		;6253   ; 480 menos: la fila 1
	add hl,bc			;6256
	call pon_en_fondo		;6257   ; el caracter E en la casilla HL, en la pantalla y en la copia
	pop af			;625a
	sub 07ch		;625b   ; la primera, en la fila 2
	ld e,a			;625d
	ld hl,(0e8c1h)		;625e   ; la casilla del horizonte
	ld bc,0fe40h		;6261   ; 448 menos: la fila 2
	add hl,bc			;6264
	call pon_en_fondo		;6265   ; el caracter E en la casilla HL, en la pantalla y en la copia
suelo_columna_siguiente:
	pop af			;6268
	inc a			;6269
	ld hl,(0e8c1h)		;626a   ; la casilla del horizonte
	inc hl			;626d
	jp suelo_columna		;626e   ; y otra vuelta
corre_horizonte:		; La fila 16, y la 2 si hay techo
	ld (0e8c3h),a		;6271   ; guarda la columna del horizonte
	ld hl,00200h		;6274   ; la fila 16
	call corre_fila		;6277   ; una fila un caracter a la izquierda, en la copia y en la pantalla
	ld a,(0e000h)		;627a   ; hay suelo (1) o solo cielo (0)
	or a			;627d   ; mira si es cero
	jp z,horizonte_vacio		;627e   ; sin suelo entra el caracter 0
	ld a,(0e8c3h)		;6281   ; la columna del horizonte
	sub 07ch		;6284   ; 0x84
	ld (0e8c3h),a		;6286   ; guarda la columna del horizonte
	jp horizonte_nuevo		;6289
horizonte_vacio:
	xor a			;628c
horizonte_nuevo:
	ld e,a			;628d
	ld hl,0021fh		;628e   ; la columna de la derecha
	call pon_en_fondo		;6291   ; el caracter E en la casilla HL, en la pantalla y en la copia
	ld a,(0e3f5h)		;6294   ; si la ronda tiene techo (la 5 y la 8)
	or a			;6297   ; mira si es cero
	ret z			;6298   ; sin techo
	ld hl,00040h		;6299   ; la fila 2
	call corre_fila		;629c   ; una fila un caracter a la izquierda, en la copia y en la pantalla
	ld hl,0e8c3h		;629f   ; la columna del horizonte
	ld e,(hl)			;62a2
	ld hl,0005fh		;62a3   ; la columna de la derecha
	call pon_en_fondo		;62a6   ; el caracter E en la casilla HL, en la pantalla y en la copia
	ret			;62a9
corre_suelo:		; Las filas 19, 20 y 21
	ld (0e8c4h),a		;62aa   ; guarda la columna del suelo
	ld hl,00260h		;62ad   ; la fila 19
	call corre_fila		;62b0   ; una fila un caracter a la izquierda, en la copia y en la pantalla
	ld hl,00280h		;62b3   ; la fila 20
	call corre_fila		;62b6   ; una fila un caracter a la izquierda, en la copia y en la pantalla
	ld hl,002a0h		;62b9   ; la fila 21
	call corre_fila		;62bc   ; una fila un caracter a la izquierda, en la copia y en la pantalla
	ld a,(0e000h)		;62bf   ; hay suelo (1) o solo cielo (0)
	or a			;62c2   ; mira si es cero
	jp z,suelo_vacio_19		;62c3   ; sin suelo entra el caracter 0
	ld a,(0e8c4h)		;62c6   ; la columna del suelo
	sub 06ah		;62c9   ; 0x96
	jp suelo_nuevo_19		;62cb
suelo_vacio_19:
	xor a			;62ce
suelo_nuevo_19:
	ld e,a			;62cf
	ld hl,0027fh		;62d0   ; la columna de la derecha
	call pon_en_fondo		;62d3   ; el caracter E en la casilla HL, en la pantalla y en la copia
	ld a,(0e000h)		;62d6   ; hay suelo (1) o solo cielo (0)
	or a			;62d9   ; mira si es cero
	jp z,suelo_vacio_20		;62da   ; sin suelo
	ld a,(0e8c4h)		;62dd   ; la columna del suelo
	sub 064h		;62e0   ; 0x9C
	jp suelo_nuevo_20		;62e2
suelo_vacio_20:
	xor a			;62e5
suelo_nuevo_20:
	ld e,a			;62e6
	ld hl,0029fh		;62e7   ; la columna de la derecha
	call pon_en_fondo		;62ea   ; el caracter E en la casilla HL, en la pantalla y en la copia
	ld a,(0e000h)		;62ed   ; hay suelo (1) o solo cielo (0)
	or a			;62f0   ; mira si es cero
	jp z,suelo_vacio_21		;62f1   ; sin suelo
	ld a,(0e8c4h)		;62f4   ; la columna del suelo
	sub 05eh		;62f7   ; 0xA2
	jp suelo_nuevo_21		;62f9
suelo_vacio_21:
	xor a			;62fc
suelo_nuevo_21:
	ld e,a			;62fd
	ld hl,002bfh		;62fe   ; la columna de la derecha
	call pon_en_fondo		;6301   ; el caracter E en la casilla HL, en la pantalla y en la copia
	ret			;6304
corre_medio:		; Las filas 17 y 18, donde van las bases, y las 0 y 1 si hay techo. A dice que columna de la base entra, o 255
	push af			;6305
	ld a,(0e007h)		;6306   ; la columna del suelo del fondo, de 0 a 5
	push af			;6309
	sub 076h		;630a   ; 0x8A: la segunda fila del dibujo
	ld (0e8c5h),a		;630c   ; guarda el caracter de arriba
	pop af			;630f
	sub 070h		;6310   ; 0x90: la tercera
	ld (0e8c6h),a		;6312   ; guarda el caracter de abajo
	ld e,a			;6315
	ld a,(0e3f5h)		;6316   ; si la ronda tiene techo (la 5 y la 8)
	ld hl,(0e8c5h)		;6319   ; el caracter de arriba
	or a			;631c
	jp z,corre_filas_de_la_base		;631d   ; sin techo
	ld a,l			;6320
	ld (0e8c5h),a		;6321   ; guarda el caracter de arriba
	push de			;6324
	ld hl,00000h		;6325   ; la fila 0
	call corre_fila		;6328   ; una fila un caracter a la izquierda, en la copia y en la pantalla
	ld hl,00020h		;632b   ; la fila 1
	call corre_fila		;632e   ; una fila un caracter a la izquierda, en la copia y en la pantalla
	ld hl,(0e8c5h)		;6331   ; el caracter de arriba
	ld e,l			;6334
	ld hl,0001fh		;6335   ; la columna de la derecha
	call pon_en_fondo		;6338   ; el caracter E en la casilla HL, en la pantalla y en la copia
	pop de			;633b
	ld hl,0003fh		;633c   ; la columna de la derecha
	call pon_en_fondo		;633f   ; el caracter E en la casilla HL, en la pantalla y en la copia
corre_filas_de_la_base:
	ld hl,00220h		;6342   ; la fila 17
	call corre_fila		;6345   ; una fila un caracter a la izquierda, en la copia y en la pantalla
	ld hl,00240h		;6348   ; la fila 18
	call corre_fila		;634b   ; una fila un caracter a la izquierda, en la copia y en la pantalla
	pop af			;634e
	cp 00ah		;634f   ; 10 o mas: no hay base
	jp nc,entra_arriba		;6351   ; solo suelo
	cp 004h		;6354   ; la base mide ocho columnas con seis dibujos: 0 1 2 3 2 3 4 5
	jp c,caracter_de_la_base		;6356
	dec a			;6359   ; las dos del medio se repiten
	dec a			;635a
caracter_de_la_base:
	push af			;635b
	sub 058h		;635c   ; 0xA8: la mitad de arriba
	ld (0e8c5h),a		;635e   ; guarda el caracter de arriba
	pop af			;6361
	sub 052h		;6362   ; 0xAE: la de abajo
	ld (0e8c6h),a		;6364   ; guarda el caracter de abajo
entra_arriba:
	ld a,(0e000h)		;6367   ; hay suelo (1) o solo cielo (0)
	or a			;636a   ; mira si es cero
	jp z,medio_vacio		;636b   ; sin suelo no se ve ni la base
	ld a,(0e8c5h)		;636e   ; el caracter de arriba
	jp medio_nuevo		;6371
medio_vacio:
	xor a			;6374
medio_nuevo:
	ld e,a			;6375
	ld hl,0023fh		;6376   ; la columna de la derecha
	call pon_en_fondo		;6379   ; el caracter E en la casilla HL, en la pantalla y en la copia
	ld a,(0e000h)		;637c   ; hay suelo (1) o solo cielo (0)
	or a			;637f   ; mira si es cero
	jp z,medio_vacio_18		;6380   ; sin suelo
	ld a,(0e8c6h)		;6383   ; el caracter de abajo
	jp medio_nuevo_18		;6386
medio_vacio_18:
	xor a			;6389
medio_nuevo_18:
	ld e,a			;638a
	ld hl,0025fh		;638b   ; la columna de la derecha
	call pon_en_fondo		;638e   ; el caracter E en la casilla HL, en la pantalla y en la copia
	ld a,(0e007h)		;6391   ; la columna del suelo del fondo, de 0 a 5
	inc a			;6394
	ld (0e007h),a		;6395   ; guarda la columna del suelo del fondo, de 0 a 5
	cp 006h		;6398   ; seis columnas
	ret c			;639a   ; aun quedan
	xor a			;639b
	ld (0e007h),a		;639c   ; la columna del suelo del fondo, de 0 a 5: a cero
	ret			;639f
pon_en_fondo:		; El caracter E en la casilla HL, en la pantalla y en la copia
	push de			;63a0
	push hl			;63a1
	ld bc,01800h		;63a2   ; el mapa
	add hl,bc			;63a5
	call escribe_vram		;63a6   ; E, en la direccion HL de la VRAM
	pop hl			;63a9
	ld bc,0e3f6h		;63aa   ; la copia
	add hl,bc			;63ad
	pop de			;63ae
	ld (hl),e			;63af
	ret			;63b0
corre_fila:		; Una fila un caracter a la izquierda, en la copia y en la pantalla
	ld (0e8c7h),hl		;63b1   ; 32 bytes en la pila
	ld hl,0ffe0h		;63b4   ; 32 bytes de sitio
	add hl,sp			;63b7   ; en la pila
	ld sp,hl			;63b8
	ld hl,(0e8c7h)		;63b9   ; la fila que se corre
	push hl			;63bc
	ld bc,0e3f6h		;63bd   ; la copia del fondo
	add hl,bc			;63c0
	push hl			;63c1
	inc hl			;63c2   ; desde la segunda columna
	push hl			;63c3
	ld hl,00006h		;63c4
	add hl,sp			;63c7   ; en la pila
	ex de,hl			;63c8
	ld bc,0001fh		;63c9   ; 31 caracteres
	pop hl			;63cc
	call copia_memoria		;63cd   ; a la pila
	pop de			;63d0
	ld bc,0001fh		;63d1   ; y de vuelta, uno antes
	ld hl,00002h		;63d4
	add hl,sp			;63d7   ; en la pila
	ex de,hl			;63d8
	ld (0e8c9h),hl		;63d9   ; guarda la copia de la fila
	ex de,hl			;63dc
	call copia_memoria		;63dd   ; BC bytes de HL a DE
	pop hl			;63e0
	ld bc,01800h		;63e1   ; y a la pantalla
	add hl,bc			;63e4
	ex de,hl			;63e5
	ld hl,(0e8c9h)		;63e6   ; la copia de la fila
	ld bc,0001fh		;63e9   ; 31 caracteres
	call copia_a_vram		;63ec   ; BC bytes de HL (memoria) a DE (VRAM)
	ld hl,00020h		;63ef   ; devuelve la pila
	add hl,sp			;63f2   ; en la pila
	ld sp,hl			;63f3
	ret			;63f4

; ----------------------------------------------------------------------
; DATOS decorados: El decorado de cada ronda
;   0x63f5..0x6405  (16 bytes)
DATA_decorados:
	defw 0b54fh,0adc0h,0b1a6h,0b2eah,0af34h,0b085h,0b40bh,0b670h	; 63f5

; ----------------------------------------------------------------------
; DATOS colores_de_base: El color de la base en cada ronda
;   0x6405..0x640d  (8 bytes)
DATA_colores_de_base:
	defb 0e1h,0f6h,0efh,0fah,031h,0feh,0f4h,0f5h	; 6405  ....1...

; ======================================================================
; CODIGO 0x640d..0x67f8  (1003 bytes)
; ======================================================================


carga_decorado:		; El decorado de la ronda en los caracteres 0x84 a 0xA7, y la base en los 0xA8 a 0xB3
	ld hl,00420h		;640d   ; el primer tercio, para el techo
	push hl			;6410
	ld hl,01420h		;6411   ; y el tercero, para el suelo
	ld (0e8cbh),hl		;6414   ; guarda el sitio del decorado
	ld bc,00120h		;6417   ; detras de los 36 caracteres
	add hl,bc			;641a
	ex de,hl			;641b
	ld a,(0e3a1h)		;641c   ; la ronda, desde 0
	cp 005h		;641f   ; rondas 1 a 5
	jp c,base_primera		;6421   ; la de las primeras
	ld hl,0b934h		;6424   ; la base de las rondas 6 a 8
	jp carga_base		;6427
base_primera:
	ld hl,0b8d4h		;642a   ; la base de las rondas 1 a 5: doce caracteres
carga_base:
	ld bc,00060h		;642d   ; doce caracteres
	call copia_a_vram		;6430   ; BC bytes de HL (memoria) a DE (VRAM)
	ld hl,0e3a1h		;6433   ; la ronda, desde 0
	ld c,(hl)			;6436
	ld b,000h		;6437
	ld hl,06405h		;6439   ; su color
	add hl,bc			;643c
	ld c,(hl)			;643d
	push bc			;643e
	ld hl,(0e8cbh)		;643f   ; el sitio del decorado
	ld (0e8cbh),hl		;6442   ; guarda el sitio del decorado
	ld bc,02120h		;6445   ; la tabla de colores
	add hl,bc			;6448
	ld de,00060h		;6449   ; los doce caracteres
	pop bc			;644c
	push bc			;644d
	call rellena_vram		;644e   ; DE bytes de valor C desde HL
	dec sp			;6451
	pop af			;6452
	inc sp			;6453
	and 0f0h		;6454   ; el caracter del medio, con fondo negro
	ld c,a			;6456
	push bc			;6457
	ld hl,(0e8cbh)		;6458   ; el sitio del decorado
	ld bc,02128h		;645b   ; los colores, del segundo al quinto caracter
	add hl,bc			;645e
	ld de,00020h		;645f
	pop bc			;6462
	call rellena_vram		;6463   ; DE bytes de valor C desde HL
	ld a,(0e3a1h)		;6466   ; la ronda, desde 0
	cp 004h		;6469   ; la ronda 5
	jp z,con_techo		;646b
	ld a,(0e3a1h)		;646e   ; la ronda, desde 0
	cp 007h		;6471   ; y la 8
	jp nz,sin_techo		;6473
con_techo:
	ld hl,00001h		;6476   ; llevan tambien techo
	jp apunta_techo		;6479
sin_techo:
	ld hl,00000h		;647c
apunta_techo:
	ld a,l			;647f
	ld (0e3f5h),a		;6480   ; guarda si la ronda tiene techo (la 5 y la 8)
	xor a			;6483
	pop hl			;6484
decorado_en_tercio:
	cp 002h		;6485   ; dos tercios
	ret nc			;6487   ; los dos tercios
	push hl			;6488
	ld hl,(0e8cbh)		;6489   ; el sitio del decorado
	ex de,hl			;648c
	push af			;648d
	ld hl,0e3a1h		;648e   ; la ronda, desde 0
	ld l,(hl)			;6491
	ld h,000h		;6492
	add hl,hl			;6494   ; dos bytes por direccion
	ld bc,063f5h		;6495   ; el de esta ronda
	add hl,bc			;6498
	ld a,(hl)			;6499
	inc hl			;649a
	ld h,(hl)			;649b
	ld l,a			;649c
	ld (0e8ceh),hl		;649d   ; guarda el dibujo del decorado
	ld bc,00024h		;64a0   ; los dibujos van detras de 36 colores
	add hl,bc			;64a3
	ld bc,00120h		;64a4
	push de			;64a7
	call copia_a_vram		;64a8   ; BC bytes de HL (memoria) a DE (VRAM)
	ld hl,(0e8ceh)		;64ab   ; el dibujo del decorado
	ex de,hl			;64ae
	ld a,(de)			;64af   ; el primer byte, bits 0 a 3
	and 00fh		;64b0   ; la letra del primer color
	pop hl			;64b2
	or a			;64b3
	jp nz,color_por_caracter		;64b4   ; distintos de cero: hay un color por caracter
	ld a,(de)			;64b7
	ld c,a			;64b8
	push hl			;64b9
	push bc			;64ba
	ex de,hl			;64bb
	ld (0e8ceh),hl		;64bc   ; guarda el dibujo del decorado
	ex de,hl			;64bf   ; si no, un solo color
	ld bc,02000h		;64c0   ; la tabla de colores
	add hl,bc			;64c3
	ld de,00120h		;64c4   ; para los 36 caracteres
	pop bc			;64c7
	call rellena_vram		;64c8   ; DE bytes de valor C desde HL
	pop de			;64cb
	push de			;64cc
	ld hl,(0e8ceh)		;64cd   ; el dibujo del decorado
	ex de,hl			;64d0
	ld hl,00001h		;64d1   ; y los dibujos, justo detras: pisa los de antes, que se copiaron 35 bytes mas alla
	add hl,de			;64d4
	ld bc,00120h		;64d5
	pop de			;64d8
	call copia_a_vram		;64d9   ; BC bytes de HL (memoria) a DE (VRAM)
	jp otro_tercio		;64dc   ; uno menos
color_por_caracter:
	xor a			;64df
	ld hl,00144h		;64e0   ; detras de colores y dibujos, los que van fila a fila
	add hl,de			;64e3
	ld (0e8d0h),hl		;64e4   ; guarda los colores fila a fila
color_de_caracter:
	cp 024h		;64e7   ; treinta y seis
	jp nc,otro_tercio		;64e9   ; ya estan los 36
	ld (0e8cdh),a		;64ec   ; guarda el caracter del decorado
	ld a,(de)			;64ef
	push de			;64f0
	inc a			;64f1   ; 255: este lleva ocho colores
	jp z,ocho_colores		;64f2   ; cada fila con su color
	ld a,(de)			;64f5
	ld c,a			;64f6
	push bc			;64f7
	ld hl,(0e8cbh)		;64f8   ; los ocho iguales
	ld bc,02000h		;64fb
	add hl,bc			;64fe
	ld de,00008h		;64ff
	pop bc			;6502
	call rellena_vram		;6503   ; DE bytes de valor C desde HL
	jp caracter_siguiente		;6506
ocho_colores:
	ld hl,(0e8cbh)		;6509   ; el sitio del decorado
	ld bc,02000h		;650c
	add hl,bc			;650f
	ex de,hl			;6510
	ld hl,(0e8d0h)		;6511   ; los colores fila a fila
	ld bc,00008h		;6514
	push hl			;6517
	call copia_a_vram		;6518   ; BC bytes de HL (memoria) a DE (VRAM)
	pop hl			;651b
	ld bc,00008h		;651c
	add hl,bc			;651f
	ld (0e8d0h),hl		;6520   ; guarda los colores fila a fila
caracter_siguiente:
	ld a,(0e8cdh)		;6523   ; el caracter del decorado
	inc a			;6526
	pop de			;6527
	inc de			;6528
	ld hl,(0e8cbh)		;6529   ; el sitio del decorado
	ld bc,00008h		;652c
	add hl,bc			;652f
	ld (0e8cbh),hl		;6530   ; guarda el sitio del decorado
	jp color_de_caracter		;6533   ; y otra vuelta
otro_tercio:
	pop af			;6536
	inc a			;6537
	pop hl			;6538
	ld (0e8cbh),hl		;6539   ; guarda el sitio del decorado
	jp decorado_en_tercio		;653c   ; y otra vuelta
siembra_estrellas:		; El cielo, en la copia del fondo
	ld c,000h		;653f   ; las primeras 16 filas, al caracter 0
	ld de,00200h		;6541   ; 512 casillas
	ld hl,0e3f6h		;6544   ; el mapa de fondo, 24 filas de 32
	call rellena_memoria		;6547   ; DE bytes de valor C desde HL
	ld bc,00000h		;654a
	ld de,0e456h		;654d   ; desde la fila 3
	ld hl,0429dh		;6550   ; LA TABLA DE AZAR ES EL PROPIO PROGRAMA: los bytes de la rutina de 0x429D en adelante
siembra_una:
	ld a,c			;6553   ; 384 casillas, doce filas
	sub 080h		;6554   ; contra 0x180, en 16 bits
	ld a,b			;6556
	sbc a,001h		;6557
	ret nc			;6559   ; ya estan las 384
	ld a,(hl)			;655a
	and 00fh		;655b   ; si el byte acaba en 0...
	jp nz,siembra_siguiente		;655d   ; no toca
	inc hl			;6560
	ld a,(hl)			;6561   ; ...el siguiente dice que caracter: 0, 1, 2 o 3
	and 003h		;6562   ; 0 no se ve
	ld (de),a			;6564
siembra_siguiente:
	inc bc			;6565
	inc de			;6566
	inc hl			;6567
	jp siembra_una		;6568   ; y otra vuelta
gira_dibujos:		; Los dibujos del vuelo que son otros dados la vuelta: catorce que no ocupan sitio en el cartucho
	xor a			;656b
gira_de_lado:
	cp 007h		;656c   ; siete en espejo
	jp nc,vuelca		;656e   ; y ahora los otros siete
	ld l,a			;6571
	ld h,000h		;6572
	add hl,hl			;6574   ; dos bytes por direccion
	ld bc,05fa4h		;6575   ; Y donde se dejan
	add hl,bc			;6578
	ld e,(hl)			;6579
	inc hl			;657a
	ld d,(hl)			;657b
	push af			;657c
	ld l,a			;657d
	ld h,000h		;657e
	add hl,hl			;6580   ; dos bytes por direccion
	ld bc,05f96h		;6581   ; los siete dibujos que se dan la vuelta de lado
	add hl,bc			;6584
	ld a,(hl)			;6585
	inc hl			;6586
	ld h,(hl)			;6587
	ld l,a			;6588
	call espejo_de_sprite		;6589   ; el sprite HL en espejo, en DE
	pop af			;658c
	inc a			;658d
	jp gira_de_lado		;658e   ; y otra vuelta
vuelca:
	xor a			;6591
vuelca_uno:
	cp 007h		;6592   ; siete boca abajo
	ret nc			;6594   ; y ya
	ld l,a			;6595
	ld h,000h		;6596
	add hl,hl			;6598   ; dos bytes por direccion
	ld bc,05fc0h		;6599   ; Y donde se dejan
	add hl,bc			;659c
	ld e,(hl)			;659d
	inc hl			;659e
	ld d,(hl)			;659f
	push af			;65a0
	ld l,a			;65a1
	ld h,000h		;65a2
	add hl,hl			;65a4   ; dos bytes por direccion
	ld bc,05fb2h		;65a5   ; los siete que se ponen boca abajo
	add hl,bc			;65a8
	ld a,(hl)			;65a9
	inc hl			;65aa
	ld h,(hl)			;65ab
	ld l,a			;65ac
	call vuelca_sprite		;65ad   ; el sprite HL boca abajo, en DE
	pop af			;65b0
	inc a			;65b1
	jp vuelca_uno		;65b2   ; y otra vuelta
carga_dibujos_del_vuelo:		; Caracteres y sprites
	ld a,001h		;65b5   ; el punto de las estrellas, a la derecha
	ld (0e3f3h),a		;65b7   ; el punto encendido de las estrellas: 1
	call gira_dibujos		;65ba   ; los dibujos del vuelo que son otros dados la vuelta: catorce que no ocupan sitio en el car
	call siembra_estrellas		;65bd   ; el cielo, en la copia del fondo
	ld c,000h		;65c0   ; con sus colores
	ld e,004h		;65c2   ; 4 a 7: el disparo del canon
	ld hl,0ad80h		;65c4   ; el disparo del canon: cuatro caracteres y sus colores
	call carga_caracteres		;65c7   ; cuatro caracteres de HL en el E y los tres siguientes, en los tres tercios
	ld c,0a0h		;65ca   ; amarillo oscuro
	ld e,034h		;65cc   ; 0x34 a 0x37: los auxiliares en vertical y en diagonal
	ld hl,0a900h		;65ce
	call carga_caracteres		;65d1   ; cuatro caracteres de HL en el E y los tres siguientes, en los tres tercios
	ld c,0a0h		;65d4
	ld e,038h		;65d6   ; 0x38 a 0x3B
	ld hl,0e876h		;65d8   ; un dibujo en espejo
	call carga_caracteres		;65db   ; cuatro caracteres de HL en el E y los tres siguientes, en los tres tercios
	ld c,0a0h		;65de
	ld e,03ch		;65e0   ; 0x3C a 0x3F
	ld hl,0e896h		;65e2   ; un dibujo vuelto
	call carga_caracteres		;65e5   ; cuatro caracteres de HL en el E y los tres siguientes, en los tres tercios
	ld c,080h		;65e8   ; rojo
	ld e,040h		;65ea   ; 0x40 a 0x4F: el rayo ancho
	ld hl,0a8c0h		;65ec   ; doce caracteres
	call carga_caracteres		;65ef   ; cuatro caracteres de HL en el E y los tres siguientes, en los tres tercios
	ld c,080h		;65f2
	ld e,044h		;65f4
	ld hl,0a8e0h		;65f6
	call carga_caracteres		;65f9   ; cuatro caracteres de HL en el E y los tres siguientes, en los tres tercios
	ld c,0d0h		;65fc   ; magenta
	ld e,048h		;65fe
	ld hl,0e836h		;6600   ; un dibujo en espejo
	call carga_caracteres		;6603   ; cuatro caracteres de HL en el E y los tres siguientes, en los tres tercios
	ld c,030h		;6606   ; verde claro
	ld e,04ch		;6608
	ld hl,0e856h		;660a   ; un dibujo en espejo
	call carga_caracteres		;660d   ; cuatro caracteres de HL en el E y los tres siguientes, en los tres tercios
	ld c,000h		;6610   ; con sus colores
	ld e,050h		;6612   ; 0x50 a 0x53: la bomba
	ld hl,0a858h		;6614   ; cuatro caracteres y sus colores
	call carga_caracteres		;6617   ; cuatro caracteres de HL en el E y los tres siguientes, en los tres tercios
	ld c,0a0h		;661a
	ld e,054h		;661c   ; 0x54 a 0x57: el estallido
	ld hl,0a898h		;661e   ; caracter del estallido
	call carga_caracteres		;6621   ; cuatro caracteres de HL en el E y los tres siguientes, en los tres tercios
	ld hl,00000h		;6624
estrellas_en_tercio:
	ld a,l			;6627   ; tres tercios, 2 KB cada uno
	sub 001h		;6628   ; contra 0x1001, en 16 bits
	ld a,h			;662a
	sbc a,010h		;662b
	jp nc,sprites_del_vuelo		;662d   ; ya estan los tres tercios
	push hl			;6630
	ld bc,00009h		;6631   ; caracter 1, segunda fila
	add hl,bc			;6634
	ld a,(0e3f3h)		;6635   ; el punto encendido de las estrellas
	ld e,a			;6638
	call escribe_vram		;6639   ; E, en la direccion HL de la VRAM
	pop hl			;663c
	push hl			;663d
	ld bc,00011h		;663e   ; caracter 2, segunda fila
	add hl,bc			;6641
	ld a,(0e3f3h)		;6642   ; el punto encendido de las estrellas
	ld e,a			;6645
	call escribe_vram		;6646   ; E, en la direccion HL de la VRAM
	pop hl			;6649
	push hl			;664a
	ld bc,0001fh		;664b   ; caracter 3, ultima fila
	add hl,bc			;664e
	ld a,(0e3f3h)		;664f   ; el punto encendido de las estrellas
	ld e,a			;6652
	call escribe_vram		;6653   ; E, en la direccion HL de la VRAM
	pop hl			;6656
	push hl			;6657
	ld bc,02200h		;6658   ; los colores: letras blancas
	add hl,bc			;665b
	ld de,00008h		;665c
	ld c,0f0h		;665f   ; blanco
	call rellena_vram		;6661   ; DE bytes de valor C desde HL
	pop hl			;6664
	push hl			;6665
	ld bc,02208h		;6666   ; el disparo del canon
	add hl,bc			;6669
	ld de,00010h		;666a
	ld c,0a0h		;666d   ; amarillo oscuro
	call rellena_vram		;666f   ; DE bytes de valor C desde HL
	pop hl			;6672
	push hl			;6673
	ld bc,02238h		;6674   ; el caracter 7
	add hl,bc			;6677
	ld de,00008h		;6678
	ld c,070h		;667b   ; azul claro
	call rellena_vram		;667d   ; DE bytes de valor C desde HL
	pop hl			;6680
	push hl			;6681
	ld bc,02248h		;6682   ; el 9
	add hl,bc			;6685
	ld de,00008h		;6686
	ld c,030h		;6689   ; verde claro
	call rellena_vram		;668b   ; DE bytes de valor C desde HL
	pop hl			;668e
	push hl			;668f
	ld bc,02250h		;6690   ; y el 10
	add hl,bc			;6693
	ld de,00008h		;6694
	ld c,050h		;6697   ; azul
	call rellena_vram		;6699   ; DE bytes de valor C desde HL
	pop hl			;669c
	ld bc,00800h		;669d
	add hl,bc			;66a0
	jp estrellas_en_tercio		;66a1   ; y otra vuelta
sprites_del_vuelo:
	ld e,000h		;66a4   ; los sprites 0 a 11, de uno en uno
	ld hl,0ad60h		;66a6   ; sprite del robot 0
	push de			;66a9
	call carga_sprite		;66aa   ; los 32 bytes de HL al sprite E
	pop de			;66ad
	inc e			;66ae
	ld hl,0acc0h		;66af   ; cinco sprites, del 1 al 5: cuerpo y piernas
	push de			;66b2
	call carga_sprite		;66b3   ; los 32 bytes de HL al sprite E
	pop de			;66b6
	inc e			;66b7
	ld hl,0ace0h		;66b8
	push de			;66bb
	call carga_sprite		;66bc   ; los 32 bytes de HL al sprite E
	pop de			;66bf
	inc e			;66c0
	ld hl,0ad00h		;66c1
	push de			;66c4
	call carga_sprite		;66c5   ; los 32 bytes de HL al sprite E
	pop de			;66c8
	inc e			;66c9
	ld hl,0ad20h		;66ca
	push de			;66cd
	call carga_sprite		;66ce   ; los 32 bytes de HL al sprite E
	pop de			;66d1
	inc e			;66d2
	ld hl,0ad40h		;66d3
	push de			;66d6
	call carga_sprite		;66d7   ; los 32 bytes de HL al sprite E
	pop de			;66da
	inc e			;66db
	ld hl,0a7b8h		;66dc   ; la capsula de la vida
	push de			;66df
	call carga_sprite		;66e0   ; los 32 bytes de HL al sprite E
	pop de			;66e3
	inc e			;66e4
	ld hl,0a818h		;66e5   ; el segundo dibujo de disparo enemigo
	push de			;66e8
	call carga_sprite		;66e9   ; los 32 bytes de HL al sprite E
	pop de			;66ec
	inc e			;66ed
	ld hl,0a838h		;66ee   ; el tercero
	push de			;66f1
	call carga_sprite		;66f2   ; los 32 bytes de HL al sprite E
	pop de			;66f5
	inc e			;66f6
	ld hl,0a8a0h		;66f7   ; el primer dibujo de disparo enemigo
	push de			;66fa
	call carga_sprite		;66fb   ; los 32 bytes de HL al sprite E
	pop de			;66fe
	inc e			;66ff
	ld hl,0a778h		;6700   ; la explosion y el chispazo, grandes
	push de			;6703
	call carga_sprite		;6704   ; los 32 bytes de HL al sprite E
	pop de			;6707
	inc e			;6708
	ld hl,0a798h		;6709   ; lo mismo, pequeno
	push de			;670c
	call carga_sprite		;670d   ; los 32 bytes de HL al sprite E
	pop hl			;6710
	inc l			;6711
	ld h,000h		;6712
	add hl,hl			;6714   ; por 32
	add hl,hl			;6715
	add hl,hl			;6716
	add hl,hl			;6717
	add hl,hl			;6718
	ld bc,03800h		;6719   ; la tabla de dibujos
	add hl,bc			;671c
	ld e,l			;671d
	ld d,h			;671e
	push hl			;671f
	ld bc,003a0h		;6720   ; veintinueve seguidos: del 12 al 40
	ld hl,0a920h		;6723   ; veintinueve sprites: del 12 al 40
	call copia_a_vram		;6726   ; BC bytes de HL (memoria) a DE (VRAM)
	pop hl			;6729
	ld bc,003a0h		;672a   ; detras de los veintinueve
	add hl,bc			;672d
	ex de,hl			;672e
	ld bc,00140h		;672f   ; y los diez girados: del 41 al 50
	ld hl,0e6f6h		;6732   ; los dibujos girados
	call copia_a_vram		;6735   ; BC bytes de HL (memoria) a DE (VRAM)
	ld e,033h		;6738   ; el 51
	ld hl,0a7d8h		;673a   ; el humo del suelo
	call carga_sprite		;673d   ; los 32 bytes de HL al sprite E
	ret			;6740

; ----------------------------------------------------------------------
; ===== LOS SPRITES DEL VUELO =====
; ----------------------------------------------------------------------
pinta_robot:		; Tres sprites: cabeza, cuerpo y piernas
	ld a,(0e3f4h)		;6741   ; la cuenta que da el color de las estrellas
	add a,010h		;6744   ; las estrellas cambian de color
	ld (0e3f4h),a		;6746   ; guarda la cuenta que da el color de las estrellas
	ld a,(0e39ah)		;6749   ; la x del jugador
	ld (0e39ch),a		;674c   ; guarda la x donde esta pintado el jugador
	ld (0e8d3h),a		;674f   ; guarda la x del robot
	ld a,(0e00bh)		;6752   ; el dibujo de las piernas
	ld (0e00ch),a		;6755   ; guarda las piernas, para el sprite
	ld (0e8d5h),a		;6758   ; guarda las piernas del robot
	ld hl,01b00h		;675b
	ld (0e8d6h),hl		;675e   ; guarda el sitio en la tabla de sprites
	xor a			;6761
	ld (0e8d2h),a		;6762   ; el sprite del robot, de 0 a 2: a cero
	push af			;6765
	ld a,(0e39bh)		;6766   ; la y del jugador
	ld (0e39dh),a		;6769   ; guarda la y donde esta pintado el jugador
	ld e,a			;676c
	pop af			;676d
robot_sprite:
	cp 003h		;676e   ; tres
	jp nc,robot_estallando		;6770   ; ya estan
	push af			;6773
	cp 002h		;6774   ; el tercero
	jp nz,robot_y		;6776   ; no es ese
	ld a,e			;6779
	add a,010h		;677a   ; dieciseis puntos mas abajo
	ld e,a			;677c
robot_y:
	ld hl,(0e8d6h)		;677d   ; el sitio en la tabla de sprites
	inc hl			;6780
	push hl			;6781
	dec hl			;6782
	ld a,e			;6783
	ld (0e8d4h),a		;6784   ; guarda la y del robot
	call escribe_en_las_dos		;6787   ; la y, en las dos tablas
	ld hl,0e8d3h		;678a   ; la x del robot
	ld c,(hl)			;678d
	ld e,c			;678e
	pop hl			;678f
	inc hl			;6790
	push hl			;6791
	dec hl			;6792
	call escribe_en_las_dos		;6793   ; la x
	ld a,(0e399h)		;6796   ; el estado del jugador
	cp 003h		;6799   ; estallando
	jp nz,robot_dibujo		;679b   ; en vuelo
	ld a,028h		;679e   ; el dibujo de la explosion
	jp robot_pon_dibujo		;67a0
robot_dibujo:
	ld a,(0e8d2h)		;67a3   ; el sprite del robot, de 0 a 2
	cp 002h		;67a6   ; los dos primeros, los sprites 0 y 1
	jp nc,robot_piernas		;67a8   ; el tercero
	add a,a			;67ab   ; cuatro por sprite
	add a,a			;67ac
	jp robot_pon_dibujo		;67ad
robot_piernas:
	ld a,(0e8d5h)		;67b0   ; el tercero, segun la direccion
robot_pon_dibujo:
	ld e,a			;67b3
	pop hl			;67b4
	inc hl			;67b5
	ld (0e8d6h),hl		;67b6   ; guarda el sitio en la tabla de sprites
	dec hl			;67b9
	call escribe_en_las_dos		;67ba   ; E en el sitio HL de las dos tablas de sprites
	pop af			;67bd
	push af			;67be
	cp 001h		;67bf   ; el primero
	jp c,robot_azul		;67c1   ; el primero
	ld a,(0e003h)		;67c4   ; los otros dos, blancos o rojos
	jp robot_pon_color		;67c7
robot_azul:
	ld a,005h		;67ca   ; azul claro
robot_pon_color:
	ld e,a			;67cc
	ld hl,(0e8d6h)		;67cd   ; el sitio en la tabla de sprites
	inc hl			;67d0
	ld (0e8d6h),hl		;67d1   ; guarda el sitio en la tabla de sprites
	dec hl			;67d4
	call escribe_en_las_dos		;67d5   ; E en el sitio HL de las dos tablas de sprites
	pop af			;67d8
	inc a			;67d9
	ld (0e8d2h),a		;67da   ; guarda el sprite del robot, de 0 a 2
	ld hl,0e8d4h		;67dd   ; la y del robot
	ld e,(hl)			;67e0
	jp robot_sprite		;67e1   ; y otra vuelta
robot_estallando:
	ld a,(0e399h)		;67e4   ; el estado del jugador
	cp 003h		;67e7   ; mira si es otra cosa que 3
	jp nz,y_las_estrellas		;67e9   ; sigue entero
	ld e,0bfh		;67ec   ; solo una explosion: el primero, fuera de la pantalla
	ld hl,01b00h		;67ee
	call escribe_en_las_dos		;67f1   ; E en el sitio HL de las dos tablas de sprites
y_las_estrellas:
	call mueve_estrellas		;67f4
	ret			;67f7

; ----------------------------------------------------------------------
; DATOS estrellas_en_color: Donde esta el color de cada estrella en la VRAM:
;   tres caracteres en dos tercios
;   0x67f8..0x6804  (12 bytes)
DATA_estrellas_en_color:
	defw 02009h,02011h,0201fh,02809h,02811h,0281fh	; 67f8

; ======================================================================
; CODIGO 0x6804..0x689d  (153 bytes)
; ======================================================================


mueve_estrellas:
	ld a,(0e396h)		;6804   ; la cuenta que hace de azar
	ld b,006h		;6807   ; una de las seis por vuelta
	call divide		;6809   ; A entre B: el cociente en A y el resto en B
	ld l,b			;680c
	ld h,000h		;680d
	add hl,hl			;680f   ; dos bytes por direccion
	ld bc,067f8h		;6810   ; donde esta el color de cada estrella en la VRAM: tres caracteres en dos tercios
	add hl,bc			;6813
	ld a,(hl)			;6814
	inc hl			;6815
	ld h,(hl)			;6816
	ld l,a			;6817
	ld a,(0e3f4h)		;6818   ; la cuenta que da el color de las estrellas
	and 0f0h		;681b   ; el color: los cuatro bits altos de la cuenta
	ld e,a			;681d
	call escribe_vram		;681e   ; E, en la direccion HL de la VRAM
	ld a,(0e3f3h)		;6821   ; el punto encendido de las estrellas
	add a,a			;6824   ; el punto encendido, uno a la izquierda
	ld (0e3f3h),a		;6825   ; guarda el punto encendido de las estrellas
	or a			;6828
	jp nz,puntos_de_estrellas		;6829   ; sin salirse del caracter
	ld a,001h		;682c   ; vuelve a la derecha...
	ld (0e3f3h),a		;682e   ; el punto encendido de las estrellas: 1
	ld a,003h		;6831   ; ...y corren las filas 3 a 14
	ld hl,00060h		;6833
corre_estrellas:
	cp 00fh		;6836
	jp nc,puntos_de_estrellas		;6838   ; ya estan las doce
	push hl			;683b
	ld bc,0e3f6h		;683c   ; el mapa de fondo, 24 filas de 32
	add hl,bc			;683f
	ld (0e8d8h),a		;6840   ; guarda la fila de estrellas
	ld a,(hl)			;6843   ; el caracter que sale por la izquierda...
	pop hl			;6844
	ld (0e8d9h),hl		;6845   ; guarda la casilla de la fila
	push hl			;6848
	push af			;6849
	call corre_fila		;684a   ; una fila un caracter a la izquierda, en la copia y en la pantalla
	pop de			;684d
	ld e,d			;684e
	ld hl,(0e8d9h)		;684f   ; la casilla de la fila
	ld bc,0001fh		;6852   ; ...entra por la derecha
	add hl,bc			;6855
	call pon_en_fondo		;6856   ; el caracter E en la casilla HL, en la pantalla y en la copia
	ld a,(0e8d8h)		;6859   ; la fila de estrellas
	inc a			;685c
	pop hl			;685d
	ld bc,00020h		;685e
	add hl,bc			;6861
	jp corre_estrellas		;6862   ; y otra vuelta
puntos_de_estrellas:
	ld hl,00000h		;6865
estrellas_de_un_tercio:
	ld a,l			;6868
	sub 001h		;6869   ; dos tercios
	ld a,h			;686b
	sbc a,010h		;686c
	ret nc			;686e   ; los dos tercios
	push hl			;686f
	ld bc,00009h		;6870   ; el punto nuevo, en los tres caracteres
	add hl,bc			;6873
	ld a,(0e3f3h)		;6874   ; el punto encendido de las estrellas
	ld e,a			;6877
	call escribe_vram		;6878   ; E, en la direccion HL de la VRAM
	pop hl			;687b
	push hl			;687c
	ld bc,00011h		;687d   ; la segunda fila del caracter 2
	add hl,bc			;6880
	ld a,(0e3f3h)		;6881   ; el punto encendido de las estrellas
	ld e,a			;6884
	call escribe_vram		;6885   ; E, en la direccion HL de la VRAM
	pop hl			;6888
	push hl			;6889
	ld bc,0001fh		;688a   ; la ultima del caracter 3
	add hl,bc			;688d
	ld a,(0e3f3h)		;688e   ; el punto encendido de las estrellas
	ld e,a			;6891
	call escribe_vram		;6892   ; E, en la direccion HL de la VRAM
	pop hl			;6895
	ld bc,00800h		;6896
	add hl,bc			;6899
	jp estrellas_de_un_tercio		;689a   ; y otra vuelta

; ----------------------------------------------------------------------
; DATOS caracter_por_direccion: El caracter de cada disparo, por direccion
;   0x689d..0x68a5  (8 bytes)
DATA_caracter_por_direccion:
	defb 03dh,039h,004h,03bh,034h,035h,036h,03ch	; 689d  =9.;456<

; ======================================================================
; CODIGO 0x68a5..0x6a24  (383 bytes)
; ======================================================================


pinta_disparo:		; Dos por dos caracteres, o uno solo para los auxiliares
	ex de,hl			;68a5
	ex de,hl			;68a6
	ld (0e8dbh),hl		;68a7   ; guarda el disparo
	ex de,hl			;68aa
	ld hl,00001h		;68ab   ; la direccion
	add hl,de			;68ae
	ld l,(hl)			;68af
	ld h,000h		;68b0
	ld bc,0689dh		;68b2   ; su caracter
	add hl,bc			;68b5
	ld c,(hl)			;68b6
	xor a			;68b7
	ld (0e8ddh),a		;68b8   ; la fila del disparo: a cero
	ld hl,00003h		;68bb   ; la y del disparo
	add hl,de			;68be
	ld a,(hl)			;68bf   ; apunta donde se pinta, para borrarlo despues
	ld hl,00005h		;68c0   ; la y pintada
	add hl,de			;68c3
	ld (hl),a			;68c4
	ld (0e8e0h),a		;68c5   ; guarda la y del caracter
disparo_fila:
	ld a,(0e8ddh)		;68c8   ; la fila del disparo
	cp 002h		;68cb   ; dos filas
	ret nc			;68cd   ; ya estan las dos
	ld e,000h		;68ce
	ld hl,0e8deh		;68d0   ; la columna del disparo
	ld (hl),e			;68d3
	ld hl,(0e8dbh)		;68d4   ; el disparo
	ex de,hl			;68d7
	ld hl,00002h		;68d8   ; la x del disparo
	add hl,de			;68db
	ld a,(hl)			;68dc
	ld hl,00004h		;68dd   ; la x pintada
	add hl,de			;68e0
	ld (hl),a			;68e1
	ld (0e8dfh),a		;68e2   ; guarda la x del caracter
disparo_columna:
	ld hl,0e8deh		;68e5   ; la columna del disparo
	ld e,(hl)			;68e8
	ld a,e			;68e9
	cp 002h		;68ea   ; dos columnas
	jp nc,disparo_fila_siguiente		;68ec   ; ya estan las dos
	ld a,(0e8e0h)		;68ef   ; la y del caracter
	ld e,a			;68f2
	ld a,(0e8dfh)		;68f3   ; la x del caracter
	push bc			;68f6
	call pinta_caracter		;68f7   ; el caracter C en el punto A, E (a multiplos de ocho)
	pop bc			;68fa
	ld a,c			;68fb
	cp 034h		;68fc   ; los auxiliares son de un caracter
	ret nc			;68fe   ; con uno basta
	ld hl,0e8deh		;68ff   ; la columna del disparo
	ld e,(hl)			;6902
	inc e			;6903
	ld hl,0e8deh		;6904   ; la columna del disparo
	ld (hl),e			;6907
	ld a,(0e8dfh)		;6908   ; la x del caracter
	add a,008h		;690b
	ld (0e8dfh),a		;690d   ; guarda la x del caracter
	inc c			;6910
	jp disparo_columna		;6911   ; y otra vuelta
disparo_fila_siguiente:
	ld a,(0e8ddh)		;6914   ; la fila del disparo
	inc a			;6917
	ld (0e8ddh),a		;6918   ; guarda la fila del disparo
	ld a,(0e8e0h)		;691b   ; la y del caracter
	add a,008h		;691e
	ld (0e8e0h),a		;6920   ; guarda la y del caracter
	jp disparo_fila		;6923   ; y otra vuelta
borra_disparo:		; Devuelve el fondo en sus cuatro casillas
	ld c,l			;6926
	ld b,h			;6927
	ld e,000h		;6928
	ld hl,00005h		;692a   ; la y pintada
	add hl,bc			;692d
	ld a,(hl)			;692e
	ld (0e8e4h),a		;692f   ; guarda la y del caracter
borra_disparo_fila:
	ld a,e			;6932
	cp 002h		;6933
	ret nc			;6935   ; ya estan las dos
	push de			;6936
	ld e,000h		;6937
	ld hl,00004h		;6939   ; la x pintada
	add hl,bc			;693c
	ld a,(hl)			;693d
	ld (0e8e3h),a		;693e   ; guarda la x del caracter
	ld l,c			;6941
	ld h,b			;6942
	ld (0e8e1h),hl		;6943   ; guarda el disparo
borra_disparo_columna:
	ld a,e			;6946
	cp 002h		;6947
	jp nc,borra_disparo_siguiente		;6949   ; ya estan las dos
	push de			;694c
	ld a,(0e8e4h)		;694d   ; la y del caracter
	ld e,a			;6950
	ld a,(0e8e3h)		;6951   ; la x del caracter
	ld (0e8e3h),a		;6954   ; guarda la x del caracter
	call devuelve_fondo		;6957   ; el caracter de fondo que habia en el punto A, E
	pop de			;695a
	inc e			;695b
	ld a,(0e8e3h)		;695c   ; la x del caracter
	add a,008h		;695f
	ld (0e8e3h),a		;6961   ; guarda la x del caracter
	jp borra_disparo_columna		;6964   ; y otra vuelta
borra_disparo_siguiente:
	pop de			;6967
	inc e			;6968
	ld a,(0e8e4h)		;6969   ; la y del caracter
	add a,008h		;696c
	ld (0e8e4h),a		;696e   ; guarda la y del caracter
	ld hl,(0e8e1h)		;6971   ; el disparo
	ld c,l			;6974
	ld b,h			;6975
	jp borra_disparo_fila		;6976   ; y otra vuelta
pinta_sprite_enemigo:		; En las dos tablas de sprites, en orden contrario
	ex de,hl			;6979
	ld hl,0e3f4h		;697a   ; la cuenta que da el color de las estrellas
	inc (hl)			;697d   ; otro empujon al color de las estrellas
	ld hl,0000dh		;697e   ; el dibujo
	add hl,de			;6981
	ld a,(hl)			;6982
	ld hl,0000eh		;6983   ; el dibujo pintado
	add hl,de			;6986
	ld (hl),a			;6987
	ld (0e8e6h),a		;6988   ; guarda el dibujo del enemigo
	or a			;698b   ; sin dibujo todavia
	ret z			;698c   ; no pinta nada
	xor a			;698d
	ld hl,00001h		;698e   ; su sitio en la tabla de sprites
	add hl,de			;6991
	ld l,(hl)			;6992
	ld h,01bh		;6993   ; la primera tabla, 0x1B00
sprite_en_tabla:
	cp 002h		;6995   ; dos tablas
	ret nc			;6997   ; las dos
	ld (0e8e7h),hl		;6998   ; guarda el sitio en la tabla de sprites
	ld hl,00008h		;699b   ; la y
	add hl,de			;699e
	ld (0e8e5h),a		;699f   ; cual de las dos tablas: a cero
	ld a,(hl)			;69a2
	ld hl,0000ah		;69a3   ; la y pintada
	add hl,de			;69a6
	ld (hl),a			;69a7
	push de			;69a8
	ld e,a			;69a9
	ld hl,(0e8e7h)		;69aa   ; el sitio en la tabla de sprites
	ld (0e8e7h),hl		;69ad   ; guarda el sitio en la tabla de sprites
	call escribe_vram		;69b0   ; E, en la direccion HL de la VRAM
	pop de			;69b3
	ld hl,00007h		;69b4   ; la x
	add hl,de			;69b7
	ld a,(hl)			;69b8
	ld hl,00009h		;69b9   ; la x pintada
	add hl,de			;69bc
	ld (hl),a			;69bd
	push de			;69be
	ld e,a			;69bf
	ld hl,(0e8e7h)		;69c0   ; el sitio en la tabla de sprites
	inc hl			;69c3
	push hl			;69c4
	call escribe_vram		;69c5   ; E, en la direccion HL de la VRAM
	ld hl,0e8e6h		;69c8   ; el dibujo del enemigo
	ld c,(hl)			;69cb
	ld e,c			;69cc
	pop hl			;69cd
	inc hl			;69ce
	ld (0e8e7h),hl		;69cf   ; guarda el sitio en la tabla de sprites
	call escribe_vram		;69d2   ; E, en la direccion HL de la VRAM
	pop de			;69d5
	ld hl,0000bh		;69d6   ; el color
	add hl,de			;69d9
	ld a,(hl)			;69da
	ld hl,0000ch		;69db   ; el color pintado
	add hl,de			;69de
	ld (hl),a			;69df
	push de			;69e0
	ld e,a			;69e1
	ld hl,(0e8e7h)		;69e2   ; el sitio en la tabla de sprites
	inc hl			;69e5
	call escribe_vram		;69e6   ; E, en la direccion HL de la VRAM
	ld a,(0e8e5h)		;69e9   ; cual de las dos tablas
	inc a			;69ec
	pop de			;69ed
	ld hl,00001h		;69ee   ; su sitio en la tabla de sprites
	add hl,de			;69f1
	ld c,(hl)			;69f2
	ld b,000h		;69f3
	ld hl,01c0ch		;69f5   ; en la segunda, contando desde el final. FALLO: el del enemigo 0 cae en 0x1C00, fuera de la tabla (0x1B80 a 0x1BFF)
	push af			;69f8
	ld a,l			;69f9
	sub c			;69fa   ; el sitio, contado hacia atras
	ld l,a			;69fb
	ld a,h			;69fc
	sbc a,b			;69fd
	ld h,a			;69fe
	pop af			;69ff
	jp sprite_en_tabla		;6a00   ; y otra vuelta
quita_sprite_enemigo:		; Fuera de la pantalla, en las dos tablas
	ld a,(hl)			;6a03
	or a			;6a04
	ret nz			;6a05   ; aun vive
	push hl			;6a06
	inc hl			;6a07
	ld l,(hl)			;6a08
	ld h,01bh		;6a09   ; la primera tabla
	ld e,0bfh		;6a0b   ; y 0xBF: por debajo
	call escribe_vram		;6a0d   ; E, en la direccion HL de la VRAM
	pop hl			;6a10
	inc hl			;6a11
	ld c,(hl)			;6a12
	ld b,000h		;6a13
	ld hl,01c0ch		;6a15   ; la segunda, desde el final
	ld a,l			;6a18
	sub c			;6a19
	ld l,a			;6a1a
	ld a,h			;6a1b
	sbc a,b			;6a1c
	ld h,a			;6a1d
	ld e,0bfh		;6a1e
	call escribe_vram		;6a20   ; E, en la direccion HL de la VRAM
	ret			;6a23

; ----------------------------------------------------------------------
; DATOS postura_mirando_a_la_derecha
;   0x6a24..0x6a2d  (9 bytes)

; ----------------------------------------------------------------------
; ===== LA PELEA: EL JUGADOR =====
; En la base manda otro bucle, 0x7721, una vuelta por interrupcion como mucho. El robot se dibuja con 6 x 6 caracteres, y la x se cuenta de cuatro en cuatro puntos sobre un pasillo mas ancho que la pantalla.
; El estado del jugador (0xE399) es la direccion del mando como en un teclado numerico, vista hacia donde mira: 6 adelante, 4 atras, 3 abajo y adelante... Con el boton, 12 mas. 5, quieto; 10 y 12, vuelta a la guardia; 0x16 y 0x17, golpeado; 0x18 y 0x19, cayendo fuera; 0x1C, vencido.
; ----------------------------------------------------------------------
DATA_postura_mirando_a_la_derecha:
	defb 000h,008h,009h,006h,003h,002h,001h,004h,007h	; 6a24  .........

; ----------------------------------------------------------------------
; DATOS postura_mirando_a_la_izquierda: La misma, con izquierda y derecha
;   cambiadas: aqui se entra con el numero de la otra
;   0x6a2d..0x6a37  (10 bytes)
DATA_postura_mirando_a_la_izquierda:
	defb 000h,003h,002h,001h,006h,005h,004h,009h,008h,007h	; 6a2d  ..........

; ======================================================================
; CODIGO 0x6a37..0x6ac0  (137 bytes)
; ======================================================================


lee_postura:		; La postura que pide el mando; 0, ninguna
	call lee_direccion		;6a37   ; hacia donde se empuja: mando 2, mando 1 o cursores
	ld l,a			;6a3a
	ld h,000h		;6a3b
	ld bc,06a24h		;6a3d   ; postura mirando a la derecha
	add hl,bc			;6a40
	ld l,(hl)			;6a41
	inc l			;6a42
	dec l			;6a43   ; mando suelto
	jp z,postura_leida		;6a44   ; quieto
	ld a,(0e39fh)		;6a47   ; hacia donde va o mira el jugador
	inc a			;6a4a   ; mira a la izquierda (255)
	jp nz,mira_boton_de_pelea		;6a4b   ; mira a la derecha
	ld h,000h		;6a4e   ; adelante es ahora la izquierda
	ld bc,06a2dh		;6a50   ; la misma, con izquierda y derecha cambiadas: aqui se entra con el numero de la otra
	add hl,bc			;6a53
	ld l,(hl)			;6a54
mira_boton_de_pelea:
	push hl			;6a55
	call lee_boton		;6a56   ; el boton: mando 2, mando 1 o la barra
	pop hl			;6a59
	or a			;6a5a
	jp z,postura_leida		;6a5b   ; sin boton
	ld a,l			;6a5e
	add a,00ch		;6a5f   ; con el boton, doce mas
	ld l,a			;6a61
postura_leida:
	ld a,l			;6a62
	ret			;6a63
parpadea_chispazo:		; El chispazo HL: quita el sprite, y lo pinta otra vez si le quedan vueltas
	ld (0e923h),hl		;6a64   ; guarda el chispazo que se mira
	inc hl			;6a67
	ld a,(hl)			;6a68
	or a			;6a69   ; no hay
	ret z			;6a6a
	ld hl,(0e923h)		;6a6b   ; el chispazo que se mira
	push hl			;6a6e
	call quita_chispazo		;6a6f   ; fuera de la pantalla
	pop de			;6a72
	ld hl,00001h		;6a73   ; las vueltas que le quedan
	add hl,de			;6a76   ; una vuelta menos
	dec (hl)			;6a77   ; uno menos
	ld l,(hl)			;6a78
	inc l			;6a79
	dec l			;6a7a   ; se acabo
	ret z			;6a7b
	ld a,001h		;6a7c   ; ha habido golpe
	ld (0e92eh),a		;6a7e   ; si acaba de haber un golpe: 1
	ld a,l			;6a81
	cp 004h		;6a82   ; las tres ultimas, el otro dibujo
	jp nc,chispazo_grande		;6a84   ; aun no
	ld a,001h		;6a87
	jp chispazo_dibujo		;6a89
chispazo_grande:
	xor a			;6a8c
chispazo_dibujo:
	ld h,l			;6a8d
	push hl			;6a8e
	ld l,a			;6a8f
	ld h,000h		;6a90
	ld bc,07b9ah		;6a92   ; uno de dos
	add hl,bc			;6a95
	ld a,(hl)			;6a96
	ld hl,00008h		;6a97   ; el dibujo
	add hl,de			;6a9a
	ld (hl),a			;6a9b
	ld l,e			;6a9c
	ld h,d			;6a9d
	ex de,hl			;6a9e
	ld (0e923h),hl		;6a9f   ; guarda el chispazo que se mira
	ex de,hl			;6aa2
	call pinta_chispazo		;6aa3   ; lo pinta
	pop af			;6aa6
	and 002h		;6aa7   ; cambia de color cada dos vueltas
	jp z,chispazo_rojo		;6aa9
	ld hl,0000fh		;6aac   ; blanco
	jp chispazo_color		;6aaf
chispazo_rojo:
	ld hl,00008h		;6ab2
chispazo_color:
	ld a,l			;6ab5
	ld hl,(0e923h)		;6ab6   ; el chispazo que se mira
	ex de,hl			;6ab9
	ld hl,00005h		;6aba   ; el color
	add hl,de			;6abd
	ld (hl),a			;6abe
	ret			;6abf

; ----------------------------------------------------------------------
; DATOS posturas: Una rutina por estado del jugador, del 0 al 25
;   0x6ac0..0x6af4  (52 bytes)
DATA_posturas:
	defw 06bb4h,06eb1h,06f4ah,06ebch,06e5dh,06d76h,06e5dh,0711fh,0711fh,06ebch,06e0ch,06d85h,06d85h	; 6ac0
	defw 06eb1h,06f4ah,06f86h,06eb1h,06bb4h,06f86h,0711fh,0711fh,06f86h,06ff1h,06ff1h,070c2h,070c2h	; 6ada

; ======================================================================
; CODIGO 0x6af4..0x70ff  (1547 bytes)
; ======================================================================


mueve_al_jugador:		; El jugador en la pelea; devuelve 1 si ha perdido
	xor a			;6af4   ; ni golpea, ni se mueve, ni va dando vueltas, mientras no se diga
	ld (0e8f2h),a		;6af5   ; la altura del golpe del jugador; 0, no pega: a cero
	ld (0e906h),a		;6af8   ; lo que se mueve en y: a cero
	ld (0e905h),a		;6afb   ; lo que se mueve en x: a cero
	ld (0e8e9h),a		;6afe   ; si el jugador va dando vueltas en el aire (sprites): a cero
llama_postura:
	ld hl,vuelta_de_la_postura		;6b01   ; ahi volvera la rutina
	push hl			;6b04
	ld hl,0e399h		;6b05   ; el estado del jugador
	ld l,(hl)			;6b08
	ld h,000h		;6b09
	add hl,hl			;6b0b   ; dos bytes por direccion
	ld bc,06ac0h		;6b0c   ; la tabla de posturas
	add hl,bc			;6b0f
	ld c,(hl)			;6b10
	inc hl			;6b11
	ld b,(hl)			;6b12
	push bc			;6b13
	ld a,(0e39eh)		;6b14   ; las vueltas que lleva en ese estado
	ret			;6b17   ; a la rutina de la postura
vuelta_de_la_postura:
	or a			;6b18   ; A, el estado siguiente; 0 si sigue igual
	jp z,mueve_en_el_pasillo		;6b19
	cp 01ch		;6b1c   ; 0x1C: vencido
	jp nz,cambia_de_postura		;6b1e
	ld hl,(0eaf4h)		;6b21   ; los efectos pedidos, uno por bit
	ld a,h			;6b24   ; el efecto de haber perdido
	or 020h		;6b25
	ld h,a			;6b27
	ld (0eaf4h),hl		;6b28   ; guarda los efectos pedidos, uno por bit
	ld a,001h		;6b2b   ; 1: se acabo
	ret			;6b2d
cambia_de_postura:
	ld (0e399h),a		;6b2e   ; estado nuevo...
	xor a			;6b31   ; ...desde su primera vuelta
	ld (0e39eh),a		;6b32   ; vueltas que lleva el jugador en ese estado: a cero
	jp llama_postura		;6b35   ; y sin esperar a la vuelta siguiente
mueve_en_el_pasillo:
	ld a,(0e3b3h)		;6b38   ; la clase de contrario
	cp 005h		;6b3b   ; en la pelea final...
	jp c,mueve_y_repinta		;6b3d   ; los robots normales
	ld hl,0e905h		;6b40   ; lo que se mueve en x
	ld a,(0e39ah)		;6b43   ; la x del jugador
	add a,(hl)			;6b46   ; ...no se puede ir mas alla...
	sub 068h		;6b47
	cp 015h		;6b49   ; ...de una franja de 21: 0x68 a 0x7C
	jp c,mueve_y_repinta		;6b4b   ; puede
	xor a			;6b4e   ; quieto
	ld (0e905h),a		;6b4f   ; lo que se mueve en x: a cero
mueve_y_repinta:
	ld a,(0e8feh)		;6b52   ; el contrario, para no separarse mas de la cuenta
	ld c,a			;6b55
	ld de,0e39bh		;6b56   ; la y del jugador
	ld hl,0e39ah		;6b59   ; la x del jugador
	call mueve_a_uno		;6b5c   ; mueve en x y en y
	ld hl,0e39eh		;6b5f   ; vueltas que lleva el jugador en ese estado
	inc (hl)			;6b62   ; uno mas
	ld hl,(0e907h)		;6b63   ; si no cambia el dibujo...
	ex de,hl			;6b66
	ld hl,(0e909h)		;6b67   ; el dibujo del jugador que esta pintado
	ld a,e			;6b6a
	cp l			;6b6b
	jp nz,L_6B71		;6b6c   ; es otro dibujo
	ld a,d			;6b6f
	cp h			;6b70
L_6B71:
	jp nz,repinta_al_jugador		;6b71   ; a repintar
	ld hl,0e8f5h		;6b74   ; ...ni la x...
	ld a,(0e39ah)		;6b77   ; la x del jugador
	sub (hl)			;6b7a
	ld hl,0e39ch		;6b7b   ; la x donde esta pintado el jugador
	cp (hl)			;6b7e
	jp nz,repinta_al_jugador		;6b7f   ; se ha corrido
	ld hl,0e39dh		;6b82   ; ...ni la y...
	ld a,(0e39bh)		;6b85   ; la y del jugador
	cp (hl)			;6b88
	jp nz,repinta_al_jugador		;6b89   ; ha subido o bajado
	ld hl,0e8efh		;6b8c   ; ...ni hacia donde mira...
	ld a,(0e8eeh)		;6b8f   ; si el jugador mira a la derecha
	cp (hl)			;6b92
	jp nz,repinta_al_jugador		;6b93   ; se ha dado la vuelta
	ld a,(0e90fh)		;6b96   ; ...y el contrario esta lejos...
	cp 00ch		;6b99   ; mira si es 0x0C o mas
	jp nc,nada_que_pintar		;6b9b   ; esta lejos: no lo ha pisado
	ld a,(0e8edh)		;6b9e   ; ...o no le ha pasado por encima, no hay que pintar
	or a			;6ba1
	jp z,nada_que_pintar		;6ba2   ; no lo ha pisado
repinta_al_jugador:
	xor a			;6ba5
	ld (0e8edh),a		;6ba6   ; si hay que repintar al jugador porque el contrario le ha pasado por encima: a cero
	call borra_jugador		;6ba9   ; borra el dibujo anterior
	call pinta_jugador_pelea		;6bac   ; y pinta el nuevo
nada_que_pintar:
	xor a			;6baf
	ld (0e92eh),a		;6bb0   ; si acaba de haber un golpe: a cero
	ret			;6bb3   ; 0: la pelea sigue
postura_ninguna:		; Estados 0 y 17: nada
	xor a			;6bb4
	ret			;6bb5
mira_caidas_y_golpes:		; Quien se ha salido del pasillo, y quien ha dado a quien
	ld a,(0e39ah)		;6bb6   ; la x del jugador
	sub 008h		;6bb9   ; la x va de 8 a 236
	cp 0e5h		;6bbb   ; dentro
	jp c,mira_si_cae_el_contrario		;6bbd   ; dentro
	ld a,(0e39bh)		;6bc0   ; la y del jugador
	cp 060h		;6bc3   ; en el aire no se cae
	jp c,mira_si_cae_el_contrario		;6bc5   ; en el aire
	ld a,(0e399h)		;6bc8   ; el estado del jugador
	cp 018h		;6bcb   ; ya esta cayendo
	jp nc,mira_si_cae_el_contrario		;6bcd
	ld hl,0e39fh		;6bd0   ; hacia donde va o mira el jugador
	ld a,(0e903h)		;6bd3   ; hacia que lado tiene el contrario al jugador: 1 o -1
	cp (hl)			;6bd6   ; hacia que lado cae
	jp nz,cae_de_espaldas		;6bd7   ; cae hacia el otro lado
	ld a,019h		;6bda   ; 0x19: de cara
	jp apunta_caida		;6bdc
cae_de_espaldas:
	ld a,018h		;6bdf   ; 0x18: de espaldas
apunta_caida:
	ld (0e399h),a		;6be1   ; el estado del jugador: 0x18
	xor a			;6be4
	ld (0e39eh),a		;6be5   ; vueltas que lleva el jugador en ese estado: a cero
	ret			;6be8
mira_si_cae_el_contrario:
	ld a,(0e8feh)		;6be9   ; la x del contrario
	sub 008h		;6bec   ; los mismos bordes
	cp 0e5h		;6bee
	jp c,mira_golpe_del_jugador		;6bf0   ; dentro
	ld a,(0e8ffh)		;6bf3   ; la y del contrario
	cp 060h		;6bf6   ; en el aire no se cae
	jp c,mira_golpe_del_jugador		;6bf8   ; en el aire
	ld a,(0e8f8h)		;6bfb   ; el estado del contrario
	cp 018h		;6bfe   ; ya esta cayendo
	jp nc,mira_golpe_del_jugador		;6c00
	ld a,018h		;6c03   ; 0x18: cayendo
	ld (0e8f8h),a		;6c05   ; el estado del contrario: 0x18
	xor a			;6c08
	ld (0e902h),a		;6c09   ; vueltas que lleva el contrario en ese estado: a cero
	ret			;6c0c
mira_golpe_del_jugador:
	ld a,(0e8f2h)		;6c0d   ; la altura del golpe del jugador; 0, no pega
	or a			;6c10   ; mira si es cero
	jp z,mira_golpe_del_contrario		;6c11   ; no esta golpeando
	ld hl,0e39ah		;6c14   ; la x del jugador
	ld a,(0e39fh)		;6c17   ; hacia donde va o mira el jugador
	add a,a			;6c1a   ; cuatro veces la direccion
	add a,a			;6c1b
	add a,(hl)			;6c1c
	add a,004h		;6c1d   ; la mano: de 0 a 8 por delante de la x del jugador
	ld e,a			;6c1f
	ld hl,0e39bh		;6c20   ; la y del jugador
	ld a,(0e8f2h)		;6c23   ; la altura del golpe del jugador; 0, no pega
	add a,a			;6c26   ; dieciseis por la altura del golpe: 1 arriba, 2 abajo, 3 en el salto
	add a,a			;6c27
	add a,a			;6c28
	add a,a			;6c29
	add a,(hl)			;6c2a
	sub 009h		;6c2b   ; menos nueve, y la y del jugador
	ld c,a			;6c2d
	ld a,(0e3b3h)		;6c2e   ; la clase de contrario
	cp 005h		;6c31   ; 5: la pelea final
	jp c,golpe_a_robot		;6c33   ; es un robot
	ld a,(0e911h)		;6c36   ; aun dura el chispazo: no se le puede dar otra vez
	or a			;6c39
	jp nz,mira_golpe_del_contrario		;6c3a
	ld a,e			;6c3d
	cp 084h		;6c3e   ; el punto debil: x = 0x84 justo
	jp nz,mira_golpe_del_contrario		;6c40   ; no ha dado ahi
	push bc			;6c43
	ld a,(0e904h)		;6c44   ; la fuerza del golpe
	rrca			;6c47   ; la mitad
	and 07fh		;6c48
	cpl			;6c4a   ; restando
	inc a			;6c4b
	ld e,a			;6c4c
	ld hl,0e8f7h		;6c4d   ; la energia del contrario
	call suma_energia		;6c50   ; se la quita
	pop bc			;6c53
	ld e,082h		;6c54   ; el chispazo, en el punto debil
	ld hl,0e910h		;6c56   ; el chispazo sobre el contrario
	call pon_chispazo		;6c59   ; el chispazo HL, once vueltas, donde esta el que recibe
	ld a,005h		;6c5c   ; cinco vueltas sin poder darle
	ld (0e911h),a		;6c5e   ; lo que le queda al chispazo del contrario: 5
	jp mira_golpe_del_contrario		;6c61
golpe_a_robot:
	ld a,(0e8f8h)		;6c64   ; el estado del contrario
	cp 016h		;6c67   ; ya esta golpeado o cayendo
	jp nc,mira_golpe_del_contrario		;6c69
	ld a,e			;6c6c
	ld hl,0e8feh		;6c6d   ; la x del contrario
	sub (hl)			;6c70   ; la distancia en x de la mano a el
	cp 009h		;6c71   ; de 0 a 8
	jp nc,mira_golpe_del_contrario		;6c73   ; no llega
	ld a,c			;6c76
	ld hl,0e8ffh		;6c77   ; la y del contrario
	sub (hl)			;6c7a   ; y en y
	cp 030h		;6c7b   ; de 0 a 47
	jp nc,mira_golpe_del_contrario		;6c7d   ; no a esa altura
	ld a,(0e8feh)		;6c80   ; la x del contrario
	ld e,a			;6c83
	ld hl,0e910h		;6c84   ; el chispazo sobre el contrario
	call pon_chispazo		;6c87   ; el chispazo
	ld a,(0e3b0h)		;6c8a   ; SUPER GEAR
	push af			;6c8d
	ld hl,0e3b2h		;6c8e   ; el nivel del contrario
	ld a,004h		;6c91   ; cuatro menos el nivel...
	sub (hl)			;6c93
	ld b,a			;6c94
	ld a,(0e904h)		;6c95   ; ...por la fuerza del golpe
	call multiplica		;6c98   ; A por B, en A
	pop bc			;6c9b
	call dobla_a		;6c9c   ; y el doble con SUPER GEAR
	cpl			;6c9f   ; restando
	inc a			;6ca0
	ld e,a			;6ca1
	ld hl,0e8f7h		;6ca2   ; la energia del contrario
	call suma_energia		;6ca5   ; se la quita
	ld a,(0e39fh)		;6ca8   ; hacia donde va o mira el jugador
	cpl			;6cab   ; sale despedido hacia donde mira el jugador
	inc a			;6cac
	ld (0e8fbh),a		;6cad   ; guarda hacia donde sale despedido el contrario; en el saltador, si salta en corto
	ld a,016h		;6cb0   ; 0x16: golpeado
	ld (0e8f8h),a		;6cb2   ; el estado del contrario: 0x16
	xor a			;6cb5
	ld (0e902h),a		;6cb6   ; vueltas que lleva el contrario en ese estado: a cero
mira_golpe_del_contrario:
	ld a,(0e8f1h)		;6cb9   ; la altura del golpe del contrario; 0, no pega
	or a			;6cbc   ; no esta golpeando
	ret z			;6cbd   ; sin golpe
	ld hl,0e8ffh		;6cbe   ; la y del contrario
	ld a,(0e8f1h)		;6cc1   ; la altura
	add a,a			;6cc4   ; por 16
	add a,a			;6cc5
	add a,a			;6cc6
	add a,a			;6cc7
	add a,(hl)			;6cc8
	sub 009h		;6cc9   ; los mismos numeros que el jugador
	ld e,a			;6ccb
	ld hl,0e8feh		;6ccc   ; la x del contrario
	ld a,(0e903h)		;6ccf   ; hacia que lado tiene el contrario al jugador: 1 o -1
	add a,a			;6cd2   ; por 4
	add a,a			;6cd3
	add a,(hl)			;6cd4
	add a,004h		;6cd5
	call golpe_al_jugador		;6cd7   ; mira si le da
	ret			;6cda
golpe_al_jugador:		; Un golpe del contrario en A, E; devuelve 1 si le da
	ld l,a			;6cdb
	ld a,(0e3a9h)		;6cdc   ; si el jugador es invulnerable (truco)
	or a			;6cdf   ; con el truco, nunca
	jp nz,no_le_da		;6ce0
	ld a,(0e399h)		;6ce3   ; el estado del jugador
	cp 016h		;6ce6   ; ya esta golpeado o cayendo
	jp nc,no_le_da		;6ce8
	ld a,l			;6ceb
	ld hl,0e39ah		;6cec   ; la x del jugador
	sub (hl)			;6cef
	cp 009h		;6cf0   ; de 0 a 8 en x
	jp nc,no_le_da		;6cf2   ; no le llega
	ld a,e			;6cf5
	ld hl,0e39bh		;6cf6   ; la y del jugador
	sub (hl)			;6cf9
	cp 030h		;6cfa   ; de 0 a 47 en y: agachado, los golpes altos pasan por encima
	jp nc,no_le_da		;6cfc   ; no a esa altura
	ld c,e			;6cff
	ld a,(0e39ah)		;6d00   ; la x del jugador
	ld e,a			;6d03
	ld hl,0e919h		;6d04   ; el chispazo sobre el jugador
	call pon_chispazo		;6d07   ; el chispazo
	ld a,(0e3b1h)		;6d0a   ; SOLID BODY
	ld b,a			;6d0d
	ld hl,00010h		;6d0e   ; dieciseis de dano, u ocho
	call divide_por_dos		;6d11   ; HL partido por dos B veces
	ld a,l			;6d14   ; cambia el signo
	cpl			;6d15
	ld e,a			;6d16
	ld a,h			;6d17
	cpl			;6d18
	ld d,a			;6d19
	inc de			;6d1a
	ld hl,0e398h		;6d1b   ; la energia del jugador
	call suma_energia		;6d1e   ; se la quita
	ld hl,0e39fh		;6d21   ; hacia donde va o mira el jugador
	ld a,(0e903h)		;6d24   ; de cara o de espaldas
	cp (hl)			;6d27
	jp nz,le_da_de_cara		;6d28   ; mirandole
	ld a,001h		;6d2b   ; 0x17: le ha dado de espaldas
	jp apunta_golpeado		;6d2d
le_da_de_cara:
	xor a			;6d30   ; 0x16
apunta_golpeado:
	add a,016h		;6d31
	ld (0e399h),a		;6d33   ; guarda el estado del jugador
	xor a			;6d36
	ld (0e39eh),a		;6d37   ; vueltas que lleva el jugador en ese estado: a cero
	ld a,001h		;6d3a   ; 1: le ha dado
	ret			;6d3c
no_le_da:
	xor a			;6d3d
	ret			;6d3e
pon_chispazo:		; El chispazo HL, once vueltas, donde esta el que recibe
	ld b,c			;6d3f
	push bc			;6d40
	ld c,e			;6d41
	ex de,hl			;6d42
	ld hl,(0eaf4h)		;6d43   ; los efectos pedidos, uno por bit
	ld a,h			;6d46
	or 010h		;6d47   ; el efecto del golpe
	ld h,a			;6d49
	ld (0eaf4h),hl		;6d4a   ; guarda los efectos pedidos, uno por bit
	ld hl,00001h		;6d4d   ; las vueltas que le quedan
	add hl,de			;6d50
	ld (hl),00bh		;6d51   ; once vueltas
	ld a,c			;6d53
	add a,004h		;6d54   ; un poco a la derecha
	ld hl,00002h		;6d56   ; la x
	add hl,de			;6d59
	ld (hl),a			;6d5a
	pop af			;6d5b
	sub 008h		;6d5c   ; y ocho mas arriba
	ld hl,00003h		;6d5e   ; la y
	add hl,de			;6d61
	ld (hl),a			;6d62
	ld hl,00005h		;6d63   ; el color
	add hl,de			;6d66
	ld (hl),003h		;6d67   ; verde claro
	ld hl,00008h		;6d69   ; el dibujo
	add hl,de			;6d6c
	ld a,(07b9bh)		;6d6d   ; el dibujo grande
	ld (hl),a			;6d70
	ex de,hl			;6d71
	call pinta_chispazo		;6d72   ; lo pinta
	ret			;6d75
postura_quieto:		; Estado 5: en guardia
	ld hl,08a87h		;6d76   ; el dibujo de la guardia
	ld (0e907h),hl		;6d79   ; guarda el dibujo del jugador
	ld a,(0e39fh)		;6d7c   ; hacia donde va o mira el jugador
	inc a			;6d7f
	ld (0e8eeh),a		;6d80   ; hacia donde mira
	xor a			;6d83   ; 0: sigue igual
	ret			;6d84
vuelve_a_la_guardia:		; Estados 11 y 12: unas vueltas antes de poder hacer otra cosa
	ld l,a			;6d85
	ld a,(0e3afh)		;6d86   ; ACCELERATOR: golpes mas rapidos
	add a,a			;6d89
	ld b,a			;6d8a
	ld a,004h		;6d8b   ; cuatro vueltas, o dos con ACCELERATOR
	sub b			;6d8d
	cp l			;6d8e
	jp nc,espera_en_guardia		;6d8f   ; aun no
	ld a,005h		;6d92   ; 5: en guardia
	ret			;6d94
espera_en_guardia:
	ld hl,08a87h		;6d95   ; el jugador: en guardia
	ld (0e907h),hl		;6d98   ; guarda el dibujo del jugador
	ld a,(0e39fh)		;6d9b   ; hacia donde va o mira el jugador
	inc a			;6d9e
	ld (0e8eeh),a		;6d9f   ; guarda si el jugador mira a la derecha
	xor a			;6da2
	ret			;6da3
mueve_a_uno:		; Mueve a uno de los dos: HL su x, DE su y, C la x del otro
	ld a,(de)			;6da4
	push hl			;6da5
	ld hl,0e906h		;6da6   ; lo que se mueve en y
	add a,(hl)			;6da9   ; la y mas lo que se mueve
	cp 061h		;6daa   ; no baja de 0x60
	jp nc,mueve_en_x		;6dac   ; seria demasiado abajo
	ex de,hl			;6daf
	ld a,(0e906h)		;6db0   ; lo que se mueve en y
	add a,(hl)			;6db3
	ld (hl),a			;6db4
mueve_en_x:
	pop de			;6db5
	ld a,(de)			;6db6
	ld hl,0e905h		;6db7   ; lo que se mueve en x
	add a,(hl)			;6dba   ; la x mas lo que se mueve
	ld (0e925h),a		;6dbb   ; guarda la x nueva
	ld hl,0e8f5h		;6dbe   ; la x de la ventana sobre el pasillo
	sub (hl)			;6dc1   ; dentro de la ventana
	cp 035h		;6dc2   ; 0x34 de ancho: si no cabe, no se mueve
	ret nc			;6dc4   ; no se mueve en x
	ld a,(0e925h)		;6dc5   ; la x nueva
	sub c			;6dc8
	add a,024h		;6dc9   ; a menos de 0x24 del otro
	cp 049h		;6dcb   ; si no, tampoco
	ret nc			;6dcd   ; no se mueve en x
	ld a,(0e925h)		;6dce   ; la x nueva
	ld (de),a			;6dd1
	ld hl,0e8f5h		;6dd2   ; la x de la ventana sobre el pasillo
	sub (hl)			;6dd5   ; donde queda en la ventana
	ld (0e925h),a		;6dd6   ; guarda la x nueva
	sub 008h		;6dd9
	cp 025h		;6ddb
	ret c			;6ddd   ; entre 8 y 0x2C no hay que correr el fondo
	ld a,(0e925h)		;6dde   ; la x nueva
	cp 02dh		;6de1   ; por la derecha
	jp c,corre_a_la_izquierda		;6de3
	ld hl,00002h		;6de6   ; dos hacia la derecha
	jp corre_la_ventana		;6de9
corre_a_la_izquierda:
	ld hl,0fffeh		;6dec   ; dos hacia la izquierda
corre_la_ventana:
	ld a,l			;6def   ; dos de una vez: ocho puntos
	ld (0e8f6h),a		;6df0   ; guarda lo que hay que correr el fondo
	ld hl,0e8f5h		;6df3   ; la x de la ventana sobre el pasillo
	add a,(hl)			;6df6
	ld (0e8f5h),a		;6df7   ; guarda la x de la ventana sobre el pasillo
	cp 0c1h		;6dfa   ; el tope de la ventana, 0xC0
	ret c			;6dfc   ; cabe
	ld hl,0e8f6h		;6dfd   ; lo que hay que correr el fondo
	ld a,(0e8f5h)		;6e00   ; se pasa: la deja como estaba
	sub (hl)			;6e03
	ld (0e8f5h),a		;6e04   ; guarda la x de la ventana sobre el pasillo
	xor a			;6e07
	ld (0e8f6h),a		;6e08   ; lo que hay que correr el fondo: a cero
	ret			;6e0b
postura_cayendo:		; Estado 10: baja golpeando con los pies
	ld (0e926h),a		;6e0c   ; las vueltas de caida: a cero
	ld a,(0e39bh)		;6e0f   ; la y del jugador
	add a,007h		;6e12   ; a multiplos de ocho
	and 0f8h		;6e14
	ld (0e39bh),a		;6e16   ; guarda la y del jugador
	cp 060h		;6e19   ; 0x60: ya esta en el suelo
	jp c,sigue_cayendo		;6e1b   ; aun esta en el aire
	ld a,00ch		;6e1e   ; 12: vuelve a la guardia
	ret			;6e20
sigue_cayendo:
	ld a,(0e926h)		;6e21   ; las vueltas de caida
	and 001h		;6e24   ; ocho puntos, una vuelta si y otra no
	add a,a			;6e26   ; por 8
	add a,a			;6e27
	add a,a			;6e28
	ld (0e906h),a		;6e29   ; guarda lo que se mueve en y
	or a			;6e2c
	jp z,fuerza_de_la_patada		;6e2d   ; esta vuelta no baja
	ld a,(0e399h)		;6e30   ; el estado del jugador
	cp 016h		;6e33   ; golpeado no pega
	jp nc,fuerza_de_la_patada		;6e35   ; no puede pegar
	ld a,003h		;6e38   ; altura 3: por debajo de el
	ld (0e8f2h),a		;6e3a   ; la altura del golpe del jugador; 0, no pega: 3
fuerza_de_la_patada:
	ld a,004h		;6e3d   ; fuerza 4, la mayor
	ld (0e904h),a		;6e3f   ; la fuerza del golpe del jugador: 4
	ld hl,0e92eh		;6e42   ; si ya ha dado, otro dibujo
	ld l,(hl)			;6e45
	ld h,000h		;6e46
	add hl,hl			;6e48   ; dos bytes por direccion
	ld bc,0a327h		;6e49   ; dibujos patada
	add hl,bc			;6e4c
	ld a,(hl)			;6e4d
	inc hl			;6e4e
	ld h,(hl)			;6e4f
	ld l,a			;6e50
	ld (0e907h),hl		;6e51   ; guarda el dibujo del jugador
	ld a,(0e39fh)		;6e54   ; hacia donde va o mira el jugador
	inc a			;6e57
	ld (0e8eeh),a		;6e58   ; guarda si el jugador mira a la derecha
	xor a			;6e5b
	ret			;6e5c
postura_andando:		; Estados 4 y 6: atras y adelante
	ld l,a			;6e5d
	ld a,l			;6e5e
	ld (0e927h),a		;6e5f   ; guarda las vueltas andando
	ld a,(0e3afh)		;6e62   ; un paso cada ocho vueltas, o cada cuatro con ACCELERATOR
	add a,a			;6e65   ; por 4
	add a,a			;6e66
	ld b,a			;6e67
	ld a,008h		;6e68
	sub b			;6e6a
	ld e,a			;6e6b
	dec a			;6e6c
	and l			;6e6d   ; no es vuelta de paso
	jp nz,paso_dado		;6e6e   ; a medio paso
	ld hl,0e8f0h		;6e71   ; la postura que pide el mando
	ld a,(0e399h)		;6e74   ; el estado del jugador
	cp (hl)			;6e77   ; si el mando ya no pide lo mismo...
	jp z,da_un_paso		;6e78   ; sigue pidiendo lo mismo
	ld a,005h		;6e7b   ; ...en guardia
	ret			;6e7d
da_un_paso:
	push de			;6e7e
	ld a,(0e399h)		;6e7f   ; el estado del jugador
	sub 005h		;6e82   ; 4, atras (-1); 6, adelante (1)
	ld b,a			;6e84
	ld a,(0e39fh)		;6e85   ; hacia donde va o mira el jugador
	call multiplica		;6e88   ; A por B, en A
	add a,a			;6e8b   ; dos: ocho puntos por paso
	ld (0e905h),a		;6e8c   ; guarda lo que se mueve en x
	pop de			;6e8f
	ld b,e			;6e90
	ld a,(0e927h)		;6e91   ; las vueltas andando
	call divide		;6e94   ; que paso es
	and 001h		;6e97   ; dos dibujos, uno cada paso
	ld l,a			;6e99
	ld h,000h		;6e9a
	add hl,hl			;6e9c   ; dos bytes por direccion
	ld bc,0a307h		;6e9d   ; de su tabla
	add hl,bc			;6ea0
	ld a,(hl)			;6ea1
	inc hl			;6ea2
	ld h,(hl)			;6ea3
	ld l,a			;6ea4
	ld (0e907h),hl		;6ea5   ; guarda el dibujo del jugador
	ld a,(0e39fh)		;6ea8   ; hacia donde va o mira el jugador
	inc a			;6eab
	ld (0e8eeh),a		;6eac   ; guarda si el jugador mira a la derecha
paso_dado:
	xor a			;6eaf
	ret			;6eb0
postura_vuelta:		; Estados 1, 13 y 16: se da la vuelta
	ld a,(0e39fh)		;6eb1   ; hacia donde va o mira el jugador
	cpl			;6eb4   ; cambia el signo
	inc a			;6eb5
	ld (0e39fh),a		;6eb6   ; guarda hacia donde va o mira el jugador
	ld a,005h		;6eb9   ; 5: en guardia
	ret			;6ebb
postura_golpe:		; Estados 3 y 9: golpe bajo y golpe alto
	push af			;6ebc
	or a			;6ebd
	jp nz,mira_fin_de_golpe		;6ebe   ; solo la primera vuelta
	ld hl,(0eaf4h)		;6ec1   ; los efectos pedidos, uno por bit
	ld a,h			;6ec4
	or 004h		;6ec5   ; el efecto
	ld h,a			;6ec7
	ld (0eaf4h),hl		;6ec8   ; guarda los efectos pedidos, uno por bit
mira_fin_de_golpe:
	ld a,(0e3afh)		;6ecb   ; ACCELERATOR: golpes mas rapidos
	add a,a			;6ece   ; por 4
	add a,a			;6ecf
	ld b,a			;6ed0
	ld a,008h		;6ed1   ; ocho vueltas, o cuatro con ACCELERATOR
	sub b			;6ed3
	ld b,a			;6ed4
	pop af			;6ed5
	cp b			;6ed6
	jp c,golpeando		;6ed7   ; aun no
	ld a,(0e39fh)		;6eda   ; hacia donde va o mira el jugador
	cpl			;6edd   ; al acabar retrocede lo que avanzo
	inc a			;6ede
	add a,a			;6edf
	ld (0e905h),a		;6ee0   ; guarda lo que se mueve en x
	ld a,00ch		;6ee3   ; 12: vuelve a la guardia
	ret			;6ee5
golpeando:
	ld (0e928h),a		;6ee6   ; las vueltas del golpe: 0x0C
	push af			;6ee9
	ld a,(0e399h)		;6eea   ; el estado del jugador
	sub 003h		;6eed   ; los estados van de seis en seis
	ld b,006h		;6eef   ; de seis en seis
	call divide		;6ef1   ; A entre B: el cociente en A y el resto en B
	ld (0e929h),a		;6ef4   ; 0, bajo; 1, alto
	inc a			;6ef7
	ld b,a			;6ef8
	ld hl,0e3afh		;6ef9   ; ACCELERATOR: golpes mas rapidos
	ld a,002h		;6efc   ; las dos primeras vueltas arma el golpe; con ACCELERATOR, una
	sub (hl)			;6efe
	ld h,a			;6eff
	ld a,(0e928h)		;6f00   ; las vueltas del golpe
	cp h			;6f03
	jp c,armando		;6f04   ; aun lo arma: el dibujo 0
	ld a,001h		;6f07   ; ya ha salido
	jp dibujo_del_golpe		;6f09
armando:
	xor a			;6f0c
dibujo_del_golpe:
	call multiplica		;6f0d   ; 1 o 2, segun la altura
	ld l,a			;6f10
	ld h,000h		;6f11
	add hl,hl			;6f13   ; dos bytes por direccion
	ld bc,0a31fh		;6f14   ; de su tabla
	add hl,bc			;6f17
	ld a,(hl)			;6f18
	inc hl			;6f19
	ld h,(hl)			;6f1a
	ld l,a			;6f1b
	ld (0e907h),hl		;6f1c   ; guarda el dibujo del jugador
	ld a,(0e39fh)		;6f1f   ; hacia donde va o mira el jugador
	inc a			;6f22
	ld (0e8eeh),a		;6f23   ; guarda si el jugador mira a la derecha
	ld hl,0e3afh		;6f26   ; ACCELERATOR: golpes mas rapidos
	ld a,002h		;6f29
	sub (hl)			;6f2b
	pop hl			;6f2c
	ld l,h			;6f2d
	push af			;6f2e
	ld a,(0e929h)		;6f2f   ; la altura pedida
	ld e,a			;6f32
	pop af			;6f33
	cp l			;6f34   ; justo esa vuelta
	jp nz,golpe_dado		;6f35   ; no es esa vuelta
	ld a,002h		;6f38   ; fuerza 2
	ld (0e904h),a		;6f3a   ; la fuerza del golpe del jugador: 2
	sub e			;6f3d   ; altura 2 el bajo, 1 el alto
	ld (0e8f2h),a		;6f3e   ; guarda la altura del golpe del jugador; 0, no pega
	ld a,(0e39fh)		;6f41   ; hacia donde va o mira el jugador
	add a,a			;6f44   ; y un paso adelante
	ld (0e905h),a		;6f45   ; guarda lo que se mueve en x
golpe_dado:
	xor a			;6f48
	ret			;6f49
postura_agachado:		; Estados 2 y 14: agachado, con un golpe bajo al agacharse
	ld e,a			;6f4a
	ld hl,0e8f0h		;6f4b   ; la postura que pide el mando
	ld a,(0e399h)		;6f4e   ; el estado del jugador
	cp (hl)			;6f51
	jp z,sigue_agachado		;6f52   ; mientras se mantenga
	ld a,060h		;6f55   ; si no, arriba otra vez
	ld (0e39bh),a		;6f57   ; la y del jugador: 0x60
	ld a,00ch		;6f5a   ; 12: vuelve a la guardia
	ret			;6f5c
sigue_agachado:
	inc e			;6f5d
	dec e			;6f5e
	jp nz,ya_agachado		;6f5f   ; solo la primera vuelta
	ld a,002h		;6f62   ; fuerza 2, altura 2
	ld (0e904h),a		;6f64   ; la fuerza del golpe del jugador: 2
	ld (0e8f2h),a		;6f67   ; la altura del golpe del jugador; 0, no pega: 2
	jp dibuja_agachado		;6f6a
ya_agachado:
	ld a,001h		;6f6d   ; de aqui no pasa la cuenta
	ld (0e39eh),a		;6f6f   ; vueltas que lleva el jugador en ese estado: 1
dibuja_agachado:
	ld hl,091b7h		;6f72   ; el jugador: agachado
	ld (0e907h),hl		;6f75   ; guarda el dibujo del jugador
	ld a,(0e39fh)		;6f78   ; hacia donde va o mira el jugador
	inc a			;6f7b
	ld (0e8eeh),a		;6f7c   ; guarda si el jugador mira a la derecha
	ld a,070h		;6f7f   ; mas abajo: los golpes altos no le dan
	ld (0e39bh),a		;6f81   ; la y del jugador: 0x70
	xor a			;6f84
	ret			;6f85
postura_golpe_con_boton:		; Estados 15, 18 y 21: el golpe del boton
	push af			;6f86   ; doce vueltas, o seis con ACCELERATOR
	ld a,(0e3afh)		;6f87   ; ACCELERATOR: golpes mas rapidos
	add a,a			;6f8a
	ld b,a			;6f8b
	add a,a			;6f8c
	add a,b			;6f8d
	ld b,a			;6f8e
	ld a,00ch		;6f8f
	sub b			;6f91
	ld b,a			;6f92
	pop af			;6f93
	cp b			;6f94
	jp c,golpe_con_boton		;6f95   ; aun no
	ld a,(0e39fh)		;6f98   ; al acabar retrocede lo que avanzo
	cpl			;6f9b   ; cambia el signo
	inc a			;6f9c
	add a,a			;6f9d
	ld (0e905h),a		;6f9e   ; guarda lo que se mueve en x
	ld a,00ch		;6fa1   ; 12: vuelve a la guardia
	ret			;6fa3
golpe_con_boton:
	push af			;6fa4
	or a			;6fa5
	jp nz,mira_el_momento		;6fa6   ; solo la primera vuelta
	ld hl,(0eaf4h)		;6fa9   ; los efectos pedidos, uno por bit
	ld a,h			;6fac
	or 008h		;6fad   ; el efecto
	ld h,a			;6faf
	ld (0eaf4h),hl		;6fb0   ; guarda los efectos pedidos, uno por bit
	ld a,(0e39fh)		;6fb3   ; hacia donde va o mira el jugador
	add a,a			;6fb6   ; un paso adelante
	ld (0e905h),a		;6fb7   ; guarda lo que se mueve en x
mira_el_momento:
	ld a,(0e3afh)		;6fba   ; ACCELERATOR: golpes mas rapidos
	add a,a			;6fbd
	ld b,a			;6fbe
	ld a,004h		;6fbf   ; las cuatro primeras vueltas lo arma; con ACCELERATOR, dos
	sub b			;6fc1
	ld l,a			;6fc2
	pop af			;6fc3
	push af			;6fc4
	cp l			;6fc5
	jp nz,dibujo_con_boton		;6fc6   ; justo esa vuelta
	ld a,001h		;6fc9   ; altura 1. La fuerza no la pone nadie: es la del golpe anterior. Como cada pelea empieza cayendo (0x6E3D), al principio es 4
	ld (0e8f2h),a		;6fcb   ; la altura del golpe del jugador; 0, no pega: 1
dibujo_con_boton:
	pop af			;6fce
	cp l			;6fcf
	jp c,armando_con_boton		;6fd0   ; aun lo arma
	ld a,001h		;6fd3   ; ya ha salido
	jp pon_dibujo_con_boton		;6fd5
armando_con_boton:
	xor a			;6fd8
pon_dibujo_con_boton:
	ld l,a			;6fd9
	ld h,000h		;6fda
	add hl,hl			;6fdc   ; dos bytes por direccion
	ld bc,0a31bh		;6fdd   ; de su tabla
	add hl,bc			;6fe0
	ld a,(hl)			;6fe1
	inc hl			;6fe2
	ld h,(hl)			;6fe3
	ld l,a			;6fe4
	ld (0e907h),hl		;6fe5   ; guarda el dibujo del jugador
	ld a,(0e39fh)		;6fe8   ; hacia donde va o mira el jugador
	inc a			;6feb
	ld (0e8eeh),a		;6fec   ; guarda si el jugador mira a la derecha
	xor a			;6fef
	ret			;6ff0
postura_golpeado:		; Estados 0x16 y 0x17: sale despedido
	ld (0e92ah),a		;6ff1   ; las vueltas desde que le han dado: a cero
	ld a,(0e39ah)		;6ff4   ; la x del jugador
	and 0feh		;6ff7   ; a multiplos de dos
	ld (0e39ah),a		;6ff9   ; guarda la x del jugador
	ld a,(0e398h)		;6ffc   ; la energia del jugador
	or a			;6fff   ; si le queda energia
	jp nz,aun_con_energia		;7000   ; aguanta
	ld a,001h		;7003   ; 1: se la han quitado toda
	jp hacia_atras		;7005
aun_con_energia:
	xor a			;7008
hacia_atras:
	push af			;7009
	ld a,(0e399h)		;700a   ; el estado del jugador
	and 001h		;700d   ; 0x17: hacia delante
	jp z,empujado_de_cara		;700f   ; 0x16
	ld a,(0e39fh)		;7012   ; le han dado por la espalda
	jp empujon		;7015
empujado_de_cara:
	ld a,(0e39fh)		;7018   ; hacia donde va o mira el jugador
	cpl			;701b   ; cambia el signo
	inc a			;701c
empujon:
	add a,a			;701d   ; dos por vuelta
	ld (0e905h),a		;701e   ; guarda lo que se mueve en x
	ld a,(0e39bh)		;7021   ; la y del jugador
	cp 061h		;7024   ; mira si es menos de 0x61
	jp c,cae_golpeado		;7026   ; aun esta en el aire
	ld a,060h		;7029
	ld (0e39bh),a		;702b   ; la y del jugador: 0x60
cae_golpeado:
	ld a,(0e92ah)		;702e   ; como si cayera de un salto
	call postura_cayendo		;7031   ; estado 10: baja golpeando con los pies
	pop hl			;7034
	ld l,h			;7035
	or a			;7036   ; aun en el aire
	jp z,dibujo_golpeado		;7037   ; sigue cayendo
	ld a,(0e92ah)		;703a   ; las vueltas desde que le han dado
	cp 010h		;703d   ; y dieciseis vueltas como poco
	jp c,dibujo_golpeado		;703f   ; aun no
	inc l			;7042
	dec l			;7043
	jp z,se_levanta		;7044   ; le queda energia
	ld a,01ch		;7047   ; 0x1C: vencido
	ret			;7049
se_levanta:
	ld a,00ch		;704a   ; 12: vuelve a la guardia
	ret			;704c
dibujo_golpeado:
	ld a,(0e92ah)		;704d   ; las vueltas desde que le han dado
	cp 009h		;7050   ; desde la novena vuelta...
	jp c,primeras_vueltas		;7052   ; al principio, encogido
	ld a,001h		;7055
	jp mira_si_cae_del_todo		;7057
primeras_vueltas:
	xor a			;705a
mira_si_cae_del_todo:
	and l			;705b   ; ...y sin energia, el dibujo tumbado
	ld b,a			;705c
	ld a,(0e399h)		;705d   ; el estado del jugador
	and 001h		;7060
	add a,a			;7062   ; los de espaldas van detras
	add a,b			;7063
	ld l,a			;7064
	ld h,000h		;7065
	add hl,hl			;7067   ; dos bytes por direccion
	ld bc,0a32bh		;7068   ; de su tabla
	add hl,bc			;706b
	push af			;706c
	ld a,(hl)			;706d
	inc hl			;706e
	ld h,(hl)			;706f
	ld l,a			;7070
	ld (0e907h),hl		;7071   ; guarda el dibujo del jugador
	pop af			;7074
	cp 003h		;7075   ; el 3 se dibuja mirando al otro lado
	jp nz,sin_cambiar_de_lado		;7077
	ld a,001h		;707a
	jp pon_lado_golpeado		;707c
sin_cambiar_de_lado:
	xor a			;707f
pon_lado_golpeado:
	ld b,a			;7080
	ld a,(0e39fh)		;7081   ; hacia donde va o mira el jugador
	inc a			;7084
	rrca			;7085   ; la mitad
	and 07fh		;7086   ; 0 o 1
	xor b			;7088   ; cambiado si toca
	add a,a			;7089
	ld (0e8eeh),a		;708a   ; guarda si el jugador mira a la derecha
	xor a			;708d
	ret			;708e
cae_al_vacio:		; Trece vueltas cayendo fuera del pasillo: BC la x, DE la y, C las vueltas
	push hl			;708f
	inc c			;7090
	dec c			;7091
	jp nz,mira_fin_de_caida		;7092   ; solo la primera vuelta
	ld hl,(0eaf4h)		;7095   ; los efectos pedidos, uno por bit
	ld a,h			;7098   ; el efecto de la caida
	or 080h		;7099
	ld h,a			;709b
	ld (0eaf4h),hl		;709c   ; guarda los efectos pedidos, uno por bit
mira_fin_de_caida:
	ld a,c			;709f
	pop bc			;70a0
	cp 00dh		;70a1   ; trece vueltas
	jp c,sigue_al_vacio		;70a3   ; sigue cayendo
	ld a,01ch		;70a6   ; 0x1C: acabado
	ret			;70a8
sigue_al_vacio:
	ld a,(bc)			;70a9
	cp 081h		;70aa   ; por que lado ha salido
	jp c,por_la_izquierda		;70ac   ; por la izquierda
	ld hl,000f4h		;70af   ; por la derecha: x a 0xF4
	jp pon_x_de_caida		;70b2
por_la_izquierda:
	ld hl,00000h		;70b5   ; x a cero
pon_x_de_caida:
	ld a,l			;70b8
	ld (bc),a			;70b9
	ld a,(de)			;70ba
	add a,008h		;70bb   ; ocho puntos por vuelta
	and 0f8h		;70bd   ; a multiplos de ocho
	ld (de),a			;70bf
	xor a			;70c0
	ret			;70c1
postura_caido_fuera:		; Estados 0x18 y 0x19: cae al vacio
	ld a,(0e399h)		;70c2   ; el estado del jugador
	and 001h		;70c5   ; de cara o de espaldas
	add a,a			;70c7
	ld l,a			;70c8
	ld h,000h		;70c9
	add hl,hl			;70cb   ; dos bytes por direccion
	ld bc,0a32bh		;70cc   ; los mismos dibujos que golpeado
	add hl,bc			;70cf
	push af			;70d0
	ld a,(hl)			;70d1
	inc hl			;70d2
	ld h,(hl)			;70d3
	ld l,a			;70d4
	ld (0e907h),hl		;70d5   ; guarda el dibujo del jugador
	pop af			;70d8
	cp 003h		;70d9   ; el 3 mira al otro lado
	jp nz,lado_de_caida		;70db
	ld a,001h		;70de
	jp pon_lado_de_caida		;70e0
lado_de_caida:
	xor a			;70e3
pon_lado_de_caida:
	ld b,a			;70e4
	ld a,(0e39fh)		;70e5   ; hacia donde va o mira el jugador
	inc a			;70e8
	rrca			;70e9   ; la mitad
	and 07fh		;70ea   ; 0 o 1
	xor b			;70ec   ; cambiado si toca
	add a,a			;70ed
	ld (0e8eeh),a		;70ee   ; guarda si el jugador mira a la derecha
	ld a,(0e39eh)		;70f1   ; vueltas que lleva el jugador en ese estado
	ld c,a			;70f4
	ld de,0e39bh		;70f5   ; la y del jugador
	ld hl,0e39ah		;70f8   ; la x del jugador
	call cae_al_vacio		;70fb   ; trece vueltas cayendo fuera del pasillo: BC la x, DE la y, C las vueltas
	ret			;70fe

; ----------------------------------------------------------------------
; DATOS arco_de_salto: Lo que sube o baja un salto en cada una de sus 32
;   vueltas
;   0x70ff..0x711f  (32 bytes)
DATA_arco_de_salto:
	defb 0f7h,0f8h,0f8h,0f9h,0fah,0fah,0fbh,0fbh,0fch,0fch,0fdh,0fdh,0feh,0ffh,0ffh,000h	; 70ff  ................
	defb 000h,001h,001h,002h,003h,003h,004h,004h,005h,005h,006h,006h,007h,008h,008h,009h	; 710f  ................

; ======================================================================
; CODIGO 0x711f..0x71c2  (163 bytes)
; ======================================================================


postura_saltando:		; Estados 7, 8, 19 y 20: salto atras y salto adelante, dando vueltas
	ld e,a			;711f
	inc e			;7120
	dec e			;7121
	jp nz,mira_fin_de_salto		;7122   ; solo la primera vuelta
	ld hl,(0eaf4h)		;7125   ; los efectos pedidos, uno por bit
	ld a,h			;7128
	or 002h		;7129   ; el efecto
	ld h,a			;712b
	ld (0eaf4h),hl		;712c   ; guarda los efectos pedidos, uno por bit
mira_fin_de_salto:
	ld a,e			;712f
	cp 020h		;7130   ; 32 vueltas
	jp nc,se_deja_caer		;7132   ; se acabo el impulso
	ld hl,0e399h		;7135   ; el estado del jugador
	ld a,(0e8f0h)		;7138   ; mientras el mando lo siga pidiendo
	cp (hl)			;713b
	jp nz,deja_de_saltar		;713c   ; ha soltado el mando
	ld a,(0e8f8h)		;713f   ; y el contrario no este estallando
	cp 01ah		;7142   ; mira si es otra cosa que 0x1A
	jp nz,sigue_saltando		;7144   ; sigue subiendo
deja_de_saltar:
	ld a,(0e39ah)		;7147   ; solo se deja caer en una x par
	and 001h		;714a
	jp nz,sigue_saltando		;714c   ; impar: una vuelta mas
se_deja_caer:
	ld a,00ah		;714f   ; 10: cayendo, con la patada
	ret			;7151
sigue_saltando:
	ld hl,0e8f5h		;7152   ; la x de la ventana sobre el pasillo
	ld a,(0e39ah)		;7155   ; la x del jugador
	sub (hl)			;7158   ; donde esta en la ventana
	ld h,a			;7159
	ld a,(0e399h)		;715a   ; el estado del jugador
	and 001h		;715d   ; 7 y 19, hacia atras; 8 y 20, hacia delante
	jp z,salto_adelante		;715f   ; 8 o 20
	ld a,(0e39fh)		;7162   ; hacia donde va o mira el jugador
	cpl			;7165   ; cambia el signo
	inc a			;7166
	jp pon_avance_de_salto		;7167
salto_adelante:
	ld a,(0e39fh)		;716a   ; hacia donde va o mira el jugador
pon_avance_de_salto:
	ld (0e905h),a		;716d   ; guarda lo que se mueve en x
	add a,h			;7170
	sub 008h		;7171   ; en los bordes de la ventana
	push de			;7173
	cp 025h		;7174
	jp c,altura_del_salto		;7176   ; no esta en el borde
	ld a,e			;7179
	and 001h		;717a   ; ...avanza una vuelta si y otra no, pero el doble
	add a,a			;717c
	ld b,a			;717d
	ld a,(0e905h)		;717e   ; lo que se mueve en x
	call multiplica		;7181   ; A por B, en A
	ld (0e905h),a		;7184   ; guarda lo que se mueve en x
altura_del_salto:
	pop de			;7187
	ld l,e			;7188
	ld h,000h		;7189
	ld bc,070ffh		;718b   ; la curva del salto
	add hl,bc			;718e
	ld a,(hl)			;718f
	ld (0e906h),a		;7190   ; guarda lo que se mueve en y
	ld a,e			;7193
	and 003h		;7194   ; cuatro dibujos por vuelta
	ld l,a			;7196
	ld h,000h		;7197
	add hl,hl			;7199
	ex de,hl			;719a
	ld a,(0e399h)		;719b   ; el estado del jugador
	and 001h		;719e
	jp z,giro_atras		;71a0   ; hacia atras
	ld hl,0a313h		;71a3   ; hacia delante los recorre al reves
	jp pon_giro		;71a6
giro_atras:
	ld hl,0a30bh		;71a9   ; los sprites del salto hacia atras
pon_giro:
	add hl,de			;71ac
	ld a,(hl)			;71ad
	inc hl			;71ae
	ld h,(hl)			;71af
	ld l,a			;71b0
	ld (0e907h),hl		;71b1   ; guarda el dibujo del jugador
	ld a,(0e39fh)		;71b4   ; hacia donde va o mira el jugador
	inc a			;71b7
	ld (0e8eeh),a		;71b8   ; guarda si el jugador mira a la derecha
	ld a,001h		;71bb   ; no son caracteres, son sprites
	ld (0e8e9h),a		;71bd   ; si el jugador va dando vueltas en el aire (sprites): 1
	xor a			;71c0
	ret			;71c1

; ----------------------------------------------------------------------
; DATOS contrarios: Una rutina por clase de contrario: los cuatro robots, la
;   base vacia y la mole del final
;   0x71c2..0x71ce  (12 bytes)

; ----------------------------------------------------------------------
; ===== LA PELEA: EL CONTRARIO =====
; ----------------------------------------------------------------------
DATA_contrarios:
	defw 07411h,0748dh,0751fh,075d2h,07357h,0735dh	; 71c2

; ----------------------------------------------------------------------
; DATOS contrario_fuera_de_si: Y por estado: 0x16 golpeado, 0x18 cayendo
;   fuera, 0x1A estallando
;   0x71ce..0x71d4  (6 bytes)
DATA_contrario_fuera_de_si:
	defw 07635h,076d5h,07686h	; 71ce  -> contrario_golpeado contrario_cae_fuera contrario_estalla

; ======================================================================
; CODIGO 0x71d4..0x7503  (815 bytes)
; ======================================================================


mueve_al_contrario:		; Devuelve 1 si el contrario ha caido
	xor a			;71d4   ; ni golpea ni se mueve, mientras no se diga
	ld (0e8f1h),a		;71d5   ; la altura del golpe del contrario; 0, no pega: a cero
	ld (0e906h),a		;71d8   ; lo que se mueve en y: a cero
	ld (0e905h),a		;71db   ; lo que se mueve en x: a cero
	ld hl,0e39ah		;71de   ; la distancia al jugador
	ld a,(0e8feh)		;71e1   ; la x del contrario
	sub (hl)			;71e4
	ld (0e90fh),a		;71e5   ; guarda la distancia entre los dos
	and 080h		;71e8
	jp z,decide_si_retrocede		;71ea   ; ya es positivo
	ld a,(0e90fh)		;71ed   ; en positivo
	cpl			;71f0   ; cambia el signo
	inc a			;71f1
	ld (0e90fh),a		;71f2   ; guarda la distancia entre los dos
decide_si_retrocede:
	ld hl,0e39eh		;71f5   ; vueltas que lleva el jugador en ese estado
	ld a,(0e396h)		;71f8   ; la cuenta que hace de azar
	add a,(hl)			;71fb   ; un numero de azar mas, con la altura del jugador
	ld hl,0e39bh		;71fc   ; la y del jugador
	add a,(hl)			;71ff
	and 01fh		;7200   ; una de cada 32 vueltas
	jp nz,olvida_el_retroceso		;7202   ; no toca
	ld a,002h		;7205   ; en las proximas retrocedera
	ld (0e8fah),a		;7207   ; si el contrario retrocede: 2
	jp mira_de_que_lado		;720a
olvida_el_retroceso:
	ld a,(0e8fch)		;720d   ; el paso del contrario, o su x por vuelta
	dec a			;7210   ; en el paso 1 se le va pasando
	jp nz,mira_de_que_lado		;7211   ; los otros pasos no lo gastan
	ld a,(0e8fah)		;7214   ; si el contrario retrocede
	rrca			;7217   ; la mitad
	and 07fh		;7218
	ld (0e8fah),a		;721a   ; guarda si el contrario retrocede
mira_de_que_lado:
	ld hl,0e39ah		;721d   ; 1, el jugador a su derecha; -1, a su izquierda
	ld a,(0e8feh)		;7220   ; la x del contrario
	cp (hl)			;7223
	jp nc,jugador_a_la_izquierda		;7224   ; lo tiene a la izquierda
	ld hl,00001h		;7227
	jp apunta_lado		;722a
jugador_a_la_izquierda:
	ld hl,00000h		;722d
apunta_lado:
	add hl,hl			;7230   ; 0 o 1, a -1 o 1
	dec l			;7231   ; menos uno
	ld a,l			;7232
	ld (0e903h),a		;7233   ; guarda hacia que lado tiene el contrario al jugador: 1 o -1
	ld a,(0e8f8h)		;7236   ; el estado del contrario
	dec a			;7239   ; 1: en pie
	jp nz,contrario_sin_control		;723a   ; golpeado, cayendo o estallando
	ld hl,vuelta_del_contrario		;723d   ; ahi volvera la rutina
	push hl			;7240
	ld hl,0e3b3h		;7241   ; la clase de contrario
	ld l,(hl)			;7244
	ld h,000h		;7245
	add hl,hl			;7247   ; dos bytes por direccion
	ld bc,071c2h		;7248   ; la tabla de contrarios
	add hl,bc			;724b
	ld c,(hl)			;724c
	inc hl			;724d
	ld b,(hl)			;724e
	push bc			;724f
	ret			;7250   ; a la rutina de su clase
vuelta_del_contrario:
	ld a,(0e3b3h)		;7251   ; la clase de contrario
	cp 002h		;7254   ; el saltador nunca retrocede
	jp z,ruido_del_contrario		;7256   ; nunca
	ld a,(0e905h)		;7259   ; quieto: nada que cambiar
	or a			;725c
	jp z,ruido_del_contrario		;725d   ; esta parado
	ld a,(0e90fh)		;7260   ; la distancia entre los dos
	cp 00bh		;7263   ; a 11 o mas, solo si toca retroceder
	jp nc,mira_retroceso		;7265   ; esta lejos
	ld a,(0e399h)		;7268   ; el jugador se deja caer sobre el
	cp 00ah		;726b   ; mira si es 0x0A
	jp z,retrocede		;726d   ; le cae encima: se aparta
mira_retroceso:
	ld a,(0e8fah)		;7270   ; si el contrario retrocede
	or a			;7273   ; mira si es cero
	jp z,ruido_del_contrario		;7274   ; no le toca
	ld a,(0e90fh)		;7277   ; la distancia entre los dos
	cp 010h		;727a   ; a 16 o mas, tampoco
	jp nc,ruido_del_contrario		;727c   ; esta lejos
retrocede:
	ld a,(0e903h)		;727f   ; hacia que lado tiene el contrario al jugador: 1 o -1
	cpl			;7282   ; al contrario de lo que iba a hacer
	inc a			;7283
	ld (0e905h),a		;7284   ; guarda lo que se mueve en x
	xor a			;7287
	ld (0e8fah),a		;7288   ; si el contrario retrocede: a cero
	jp ruido_del_contrario		;728b
contrario_sin_control:
	ld hl,vuelta_sin_control		;728e   ; ahi volvera la rutina
	push hl			;7291
	ld a,(0e8f8h)		;7292   ; el estado del contrario
	sub 016h		;7295   ; los estados van de dos en dos
	rrca			;7297   ; la mitad
	and 07fh		;7298
	ld l,a			;729a
	ld h,000h		;729b
	add hl,hl			;729d   ; dos bytes por direccion
	ld bc,071ceh		;729e   ; la tabla
	add hl,bc			;72a1
	ld c,(hl)			;72a2
	inc hl			;72a3
	ld b,(hl)			;72a4
	push bc			;72a5
	ret			;72a6   ; a la rutina de su estado
vuelta_sin_control:
	or a			;72a7
	jp z,ruido_del_contrario		;72a8   ; aun no ha acabado
	ld a,(0e399h)		;72ab   ; el estado del jugador
	cp 007h		;72ae   ; si a la vez el jugador esta golpeando o cayendo, no cuenta todavia
	jp nc,ruido_del_contrario		;72b0   ; no cuenta
	ld a,001h		;72b3   ; 1: vencido
	ret			;72b5
ruido_del_contrario:
	ld a,(0e902h)		;72b6   ; vueltas que lleva el contrario en ese estado
	and 01fh		;72b9   ; cada 32 vueltas de su estado
	jp nz,cuenta_vuelta_del_contrario		;72bb   ; no toca
	ld hl,(0eaf4h)		;72be   ; los efectos pedidos, uno por bit
	ex de,hl			;72c1
	ld a,(0e3b3h)		;72c2   ; el efecto de su clase, uno por bit
	ld b,a			;72c5
	ld hl,00100h		;72c6   ; el bit 8, y de ahi hacia abajo
	call divide_por_dos		;72c9   ; HL partido por dos B veces
	ld a,e			;72cc   ; junto a los demas pedidos
	or l			;72cd
	ld l,a			;72ce
	ld a,d			;72cf
	or h			;72d0
	ld h,a			;72d1
	ld (0eaf4h),hl		;72d2   ; guarda los efectos pedidos, uno por bit
cuenta_vuelta_del_contrario:
	ld hl,0e902h		;72d5   ; vueltas que lleva el contrario en ese estado
	inc (hl)			;72d8   ; uno mas
	ld a,(0e3b3h)		;72d9   ; la clase de contrario
	cp 004h		;72dc   ; clases 0 a 3: se mueven por el pasillo
	jp c,mueve_y_repinta_contrario		;72de
	ld a,(0e8f7h)		;72e1   ; la energia del contrario
	or a			;72e4   ; las otras pierden al quedarse sin energia
	jp nz,contrario_aguanta		;72e5   ; aguanta
	ld a,001h		;72e8   ; 1: vencido
	ret			;72ea
contrario_aguanta:
	xor a			;72eb
	ret			;72ec
mueve_y_repinta_contrario:
	ld a,(0e905h)		;72ed   ; lo que se mueve en x
	add a,a			;72f0   ; dos por vuelta
	ld (0e905h),a		;72f1   ; guarda lo que se mueve en x
	ld a,(0e39ah)		;72f4   ; la x del jugador
	ld c,a			;72f7   ; el jugador, para no separarse mas de la cuenta
	ld de,0e8ffh		;72f8   ; la y del contrario
	ld hl,0e8feh		;72fb   ; la x del contrario
	call mueve_a_uno		;72fe   ; mueve en x y en y
	ld a,(0e3b3h)		;7301   ; la clase de contrario
	cp 006h		;7304   ; clase 6 no hay: resto de otra cosa
	jp z,mira_si_se_ha_movido		;7306
	ld hl,(0e90bh)		;7309   ; si no cambia el dibujo...
	ex de,hl			;730c
	ld hl,(0e90dh)		;730d   ; el dibujo del contrario que esta pintado
	ld a,e			;7310
	cp l			;7311
	jp nz,L_7317		;7312
	ld a,d			;7315
	cp h			;7316
L_7317:
	jp nz,repinta_contrario		;7317   ; a repintar
mira_si_se_ha_movido:
	ld hl,0e8f5h		;731a   ; ...ni la x...
	ld a,(0e8feh)		;731d   ; la x del contrario
	sub (hl)			;7320
	ld hl,0e900h		;7321   ; la x donde esta pintado el contrario
	cp (hl)			;7324
	jp nz,repinta_contrario		;7325   ; se ha corrido
	ld hl,0e901h		;7328   ; ...ni la y...
	ld a,(0e8ffh)		;732b   ; la y del contrario
	cp (hl)			;732e
	jp nz,repinta_contrario		;732f   ; ha subido o bajado
	ld a,(0e8f8h)		;7332   ; el estado del contrario
	cp 016h		;7335   ; ...y no esta golpeado...
	jp z,mira_cruce		;7337   ; (0x17 no lo usa nadie)
	ld a,(0e8f8h)		;733a   ; el estado del contrario
	cp 017h		;733d   ; mira si es otra cosa que 0x17
	jp nz,contrario_sigue		;733f
mira_cruce:
	ld a,(0e90fh)		;7342   ; la distancia entre los dos
	cp 00ch		;7345   ; ...a doce justo del jugador, no hay que pintar
	jp nz,contrario_sigue		;7347   ; nada que repintar
repinta_contrario:
	ld a,001h		;734a   ; el jugador tambien tendra que repintarse
	ld (0e8edh),a		;734c   ; si hay que repintar al jugador porque el contrario le ha pasado por encima: 1
	call borra_contrario		;734f   ; borra el dibujo anterior
	call pinta_contrario		;7352   ; y pinta el nuevo
contrario_sigue:
	xor a			;7355
	ret			;7356
mueve_base_vacia:		; Clase 4: no hay nadie. Cae fuera en cuanto empieza, y la base queda ganada
	ld a,018h		;7357   ; 0x18: cayendo
	ld (0e8f8h),a		;7359   ; el estado del contrario: 0x18
	ret			;735c
mueve_mole:		; Clase 5, el final: una bola de tres sprites que rebota por la pantalla
	ld a,(0e902h)		;735d   ; una vuelta si y otra no
	and 001h		;7360
	jp nz,mole_sigue		;7362   ; esta vuelta, quieta
	ld a,(0e8feh)		;7365   ; la x del contrario
	sub 061h		;7368   ; entre 0x61 y 0x7B en x
	cp 01bh		;736a
	jp c,mole_rebota_en_y		;736c   ; sigue
	ld a,(0e8fch)		;736f   ; el paso del contrario, o su x por vuelta
	cpl			;7372   ; rebota
	inc a			;7373
	ld (0e8fch),a		;7374   ; guarda el paso del contrario, o su x por vuelta
mole_rebota_en_y:
	ld a,(0e8ffh)		;7377   ; la y del contrario
	sub 011h		;737a   ; entre 0x11 y 0x7F en y
	cp 06fh		;737c
	jp c,mole_avanza		;737e   ; sigue
	ld a,(0e8fdh)		;7381   ; el paso del salto del contrario, o su y por vuelta
	cpl			;7384   ; rebota
	inc a			;7385
	ld (0e8fdh),a		;7386   ; guarda el paso del salto del contrario, o su y por vuelta
mole_avanza:
	ld hl,0e8fdh		;7389   ; un punto en y
	ld a,(0e8ffh)		;738c   ; la y del contrario
	add a,(hl)			;738f
	ld (0e8ffh),a		;7390   ; guarda la y del contrario
	ld hl,0e8fch		;7393   ; y uno en x, que en la pantalla son cuatro
	ld a,(0e8feh)		;7396   ; la x del contrario
	add a,(hl)			;7399
	ld (0e8feh),a		;739a   ; guarda la x del contrario
	ld a,001h		;739d   ; 1: pega siempre que toque
	ld (0e8f1h),a		;739f   ; la altura del golpe del contrario; 0, no pega: 1
	xor a			;73a2
	ld hl,01b24h		;73a3   ; el sprite 9
	ld (0e92bh),hl		;73a6   ; guarda el sitio en la tabla de sprites
mole_tabla:
	cp 002h		;73a9   ; dos tablas de sprites
	jp nc,mole_sigue		;73ab   ; ya estan las dos
	ld e,000h		;73ae
	ld hl,0e8f5h		;73b0   ; la x de la ventana sobre el pasillo
	push af			;73b3
	ld a,(0e8feh)		;73b4   ; la x del contrario
	sub (hl)			;73b7   ; dentro de la ventana
	add a,a			;73b8   ; por cuatro
	add a,a			;73b9
mole_sprite:
	ld l,a			;73ba
	ld a,e			;73bb
	cp 003h		;73bc   ; tres sprites, a dieciseis puntos
	jp nc,mole_otra_tabla		;73be   ; ya estan los tres
	ld a,l			;73c1
	ld (0e92dh),a		;73c2   ; guarda la x del trozo
	ld h,l			;73c5
	push hl			;73c6
	ld hl,(0e92bh)		;73c7   ; el sitio en la tabla de sprites
	inc hl			;73ca
	ld (0e92bh),hl		;73cb   ; guarda el sitio en la tabla de sprites
	dec hl			;73ce
	push de			;73cf
	ld a,(0e8ffh)		;73d0   ; la y del contrario
	ld e,a			;73d3
	call escribe_vram		;73d4   ; E, en la direccion HL de la VRAM
	ld hl,(0e92dh)		;73d7   ; la x del trozo
	ld e,l			;73da
	ld hl,(0e92bh)		;73db   ; el sitio en la tabla de sprites
	inc hl			;73de
	push hl			;73df
	dec hl			;73e0
	call escribe_vram		;73e1   ; E, en la direccion HL de la VRAM
	pop hl			;73e4
	inc hl			;73e5
	push hl			;73e6
	dec hl			;73e7
	ld e,038h		;73e8   ; el dibujo de la bola
	call escribe_vram		;73ea   ; E, en la direccion HL de la VRAM
	pop hl			;73ed
	inc hl			;73ee
	ld (0e92bh),hl		;73ef   ; guarda el sitio en la tabla de sprites
	dec hl			;73f2
	ld a,(0e902h)		;73f3   ; vueltas que lleva el contrario en ese estado
	and 00fh		;73f6   ; cambia de color en cada vuelta
	ld e,a			;73f8
	call escribe_vram		;73f9   ; E, en la direccion HL de la VRAM
	pop de			;73fc
	inc e			;73fd
	pop af			;73fe
	add a,010h		;73ff
	jp mole_sprite		;7401   ; y otra vuelta
mole_otra_tabla:
	pop af			;7404
	inc a			;7405
	ld hl,01ba4h		;7406   ; el sprite 9 de la otra
	ld (0e92bh),hl		;7409   ; guarda el sitio en la tabla de sprites
	jp mole_tabla		;740c   ; y otra vuelta
mole_sigue:
	xor a			;740f
	ret			;7410
mueve_clase_0:		; Anda, y pega de cerca
	ld a,(0e3b2h)		;7411   ; cada nueve vueltas, menos dos por nivel
	add a,a			;7414
	ld b,a			;7415
	ld a,009h		;7416   ; nueve
	sub b			;7418
	ld b,a			;7419
	ld a,(0e902h)		;741a   ; vueltas que lleva el contrario en ese estado
	call divide		;741d   ; A entre B: el cociente en A y el resto en B
	inc b			;7420
	dec b			;7421
	jp z,clase_0_paso		;7422   ; toca pensar
	ld a,(0e8fch)		;7425   ; el paso del contrario, o su x por vuelta
	or a			;7428   ; mira si es cero
	jp nz,clase_0_sigue		;7429   ; si ya esta en marcha, sigue sin esperar
	ld a,(0e90fh)		;742c   ; la distancia entre los dos
	cp 00ch		;742f   ; lejos, espera
	jp nc,clase_0_sigue		;7431   ; lejos
	ld a,(0e39bh)		;7434   ; la y del jugador
	cp 030h		;7437   ; el jugador esta en el aire: espera
	jp c,clase_0_sigue		;7439   ; en el aire
clase_0_paso:
	ld a,(0e8fch)		;743c   ; tres pasos: quieto, avanza y pega
	inc a			;743f
	ld (0e8fch),a		;7440   ; guarda el paso del contrario, o su x por vuelta
	cp 003h		;7443   ; mira si es menos de 3
	jp c,clase_0_mira_paso		;7445   ; aun no ha dado la vuelta
	xor a			;7448
	ld (0e8fch),a		;7449   ; el paso del contrario, o su x por vuelta: a cero
	jp clase_0_dibujo		;744c
clase_0_mira_paso:
	ld a,(0e8fch)		;744f   ; el paso del contrario, o su x por vuelta
	dec a			;7452   ; el 1 avanza hacia el jugador
	jp nz,clase_0_pega		;7453   ; pega, o descansa
	ld a,(0e903h)		;7456   ; hacia que lado tiene el contrario al jugador: 1 o -1
	ld (0e905h),a		;7459   ; guarda lo que se mueve en x
	jp clase_0_dibujo		;745c
clase_0_pega:
	ld a,(0e8fch)		;745f   ; el 2 pega arriba; el 0, no
	rrca			;7462   ; la mitad
	and 07fh		;7463
	ld (0e8f1h),a		;7465   ; guarda la altura del golpe del contrario; 0, no pega
clase_0_dibujo:
	ld hl,0e8fch		;7468   ; el paso del contrario, o su x por vuelta
	ld l,(hl)			;746b
	ld h,000h		;746c
	add hl,hl			;746e
	ex de,hl			;746f
	ld a,(0e903h)		;7470   ; hacia que lado tiene el contrario al jugador: 1 o -1
	inc a			;7473
	rrca			;7474   ; 0 mirando a la izquierda, 1 a la derecha
	and 07fh		;7475   ; 0 o 1
	ld l,a			;7477
	ld h,000h		;7478
	add hl,hl			;747a   ; seis bytes por lado
	ld c,l			;747b
	ld b,h			;747c
	add hl,hl			;747d   ; dos bytes por direccion
	add hl,bc			;747e
	ld bc,0a333h		;747f   ; de su tabla
	add hl,bc			;7482
	add hl,de			;7483
	ld a,(hl)			;7484
	inc hl			;7485
	ld h,(hl)			;7486
	ld l,a			;7487
	ld (0e90bh),hl		;7488   ; guarda el dibujo del contrario
clase_0_sigue:
	xor a			;748b
	ret			;748c
mueve_clase_1:		; Pega bajo y alto sin parar mientras lo tenga cerca
	ld a,(0e3b2h)		;748d   ; el nivel del contrario
	add a,a			;7490   ; cada veinte vueltas, menos cuatro por nivel
	add a,a			;7491
	ld b,a			;7492
	ld a,014h		;7493   ; veinte
	sub b			;7495
	ld b,a			;7496
	ld a,(0e902h)		;7497   ; vueltas que lleva el contrario en ese estado
	call divide		;749a   ; A entre B: el cociente en A y el resto en B
	inc b			;749d
	dec b			;749e
	jp z,clase_1_paso		;749f   ; toca pensar
	ld a,(0e8fch)		;74a2   ; el paso del contrario, o su x por vuelta
	or a			;74a5   ; mira si es cero
	jp nz,clase_1_sigue		;74a6   ; si ya esta en marcha, sigue sin esperar
	ld hl,0e90fh		;74a9   ; la distancia entre los dos
	ld a,(0e3b2h)		;74ac   ; desde mas lejos cuanto mas nivel
	add a,007h		;74af
	cp (hl)			;74b1
	jp c,clase_1_sigue		;74b2   ; lejos, espera
	ld a,(0e39bh)		;74b5   ; la y del jugador
	cp 038h		;74b8   ; mira si es menos de 0x38
	jp c,clase_1_sigue		;74ba   ; el jugador esta en el aire: espera
	ld a,(0e399h)		;74bd   ; el estado del jugador
	cp 016h		;74c0   ; o golpeado: espera
	jp nc,clase_1_sigue		;74c2   ; deja que se levante
clase_1_paso:
	ld a,(0e8fch)		;74c5   ; el paso del contrario, o su x por vuelta
	inc a			;74c8
	ld (0e8fch),a		;74c9   ; guarda el paso del contrario, o su x por vuelta
	ld a,(0e8fch)		;74cc   ; el paso del contrario, o su x por vuelta
	and 001h		;74cf   ; dos pasos, y en los dos pega
	ld (0e8fch),a		;74d1   ; guarda el paso del contrario, o su x por vuelta
	ld b,a			;74d4
	ld a,002h		;74d5   ; uno abajo y otro arriba
	sub b			;74d7   ; 2 en un paso y 1 en el otro
	ld (0e8f1h),a		;74d8   ; guarda la altura del golpe del contrario; 0, no pega
	ld a,(0e903h)		;74db   ; y siempre avanzando
	ld (0e905h),a		;74de   ; guarda lo que se mueve en x
	ld hl,0e8fch		;74e1   ; el paso del contrario, o su x por vuelta
	ld l,(hl)			;74e4
	ld h,000h		;74e5
	add hl,hl			;74e7
	ex de,hl			;74e8
	ld a,(0e903h)		;74e9   ; hacia que lado tiene el contrario al jugador: 1 o -1
	inc a			;74ec
	rrca			;74ed   ; 0 a la izquierda, 1 a la derecha
	and 07fh		;74ee   ; 0 o 1
	ld l,a			;74f0
	ld h,000h		;74f1
	add hl,hl			;74f3   ; por 4
	add hl,hl			;74f4
	ld bc,0a33fh		;74f5   ; de su tabla
	add hl,bc			;74f8
	add hl,de			;74f9
	ld a,(hl)			;74fa
	inc hl			;74fb
	ld h,(hl)			;74fc
	ld l,a			;74fd
	ld (0e90bh),hl		;74fe   ; guarda el dibujo del contrario
clase_1_sigue:
	xor a			;7501
	ret			;7502

; ----------------------------------------------------------------------
; DATOS arcos_del_saltador: El salto largo y el corto, catorce pasos cada uno
;   0x7503..0x751f  (28 bytes)
DATA_arcos_del_saltador:
	defb 0e8h,0f0h,0f0h,0f8h,0f8h,0f8h,000h,000h,008h,008h,008h,010h,010h,018h	; 7503  ..............
	defb 0f8h,0f8h,0f8h,0f8h,0f8h,000h,000h,000h,000h,008h,008h,008h,008h,008h	; 7511  ..............

; ======================================================================
; CODIGO 0x751f..0x7704  (485 bytes)
; ======================================================================


mueve_clase_2:		; El saltador
	ld a,(0e3b2h)		;751f   ; espera treinta vueltas, menos ocho por nivel
	add a,a			;7522   ; por 8
	add a,a			;7523
	add a,a			;7524
	ld b,a			;7525
	ld a,01eh		;7526   ; treinta
	sub b			;7528
	ld b,a			;7529
	ld a,(0e902h)		;752a   ; vueltas que lleva el contrario en ese estado
	cp b			;752d
	jp nc,contrario_salta		;752e   ; ya esta en el aire
	ld a,(0e90fh)		;7531   ; la distancia entre los dos
	cp 018h		;7534   ; a menos de 24 dara el salto corto
	jp nc,salto_largo		;7536   ; esta lejos
	ld a,001h		;7539
	jp prepara_salto		;753b
salto_largo:
	xor a			;753e
prepara_salto:
	ld (0e8fbh),a		;753f   ; hacia donde sale despedido el contrario; en el saltador, si salta en corto: a cero
	ld a,(0e903h)		;7542   ; hacia donde este el jugador ahora: en el aire no cambia
	ld (0e8fch),a		;7545   ; guarda el paso del contrario, o su x por vuelta
	xor a			;7548
	ld (0e8fdh),a		;7549   ; el paso del salto del contrario, o su y por vuelta: a cero
	jp golpe_del_saltador		;754c
contrario_salta:
	ld a,(0e902h)		;754f   ; vueltas que lleva el contrario en ese estado
	and 001h		;7552   ; una vuelta si y otra no
	jp z,golpe_del_saltador		;7554   ; esta vuelta, quieto
	ld a,(0e8fch)		;7557   ; el paso del contrario, o su x por vuelta
	ld (0e903h),a		;755a   ; guarda hacia que lado tiene el contrario al jugador: 1 o -1
	ld (0e905h),a		;755d   ; guarda lo que se mueve en x
	ld hl,0e8fbh		;7560   ; catorce pasos por salto
	ld l,(hl)			;7563
	ld h,000h		;7564
	add hl,hl			;7566
	ld c,l			;7567
	ld b,h			;7568
	add hl,hl			;7569
	ld e,l			;756a
	ld d,h			;756b
	add hl,hl			;756c
	add hl,bc			;756d
	add hl,de			;756e
	ld a,(0e8fdh)		;756f   ; el paso del salto del contrario, o su y por vuelta
	ld e,a			;7572
	ld d,000h		;7573
	add hl,de			;7575
	ld bc,07503h		;7576   ; el arco
	add hl,bc			;7579
	ld a,(hl)			;757a
	ld (0e906h),a		;757b   ; guarda lo que se mueve en y
	ld a,(0e8fdh)		;757e   ; el paso del salto del contrario, o su y por vuelta
	inc a			;7581
	ld (0e8fdh),a		;7582   ; guarda el paso del salto del contrario, o su y por vuelta
	cp 00eh		;7585   ; el ultimo
	jp c,golpe_del_saltador		;7587   ; aun esta en el aire
	ld a,0ffh		;758a   ; la cuenta vuelve a cero: a esperar otra vez
	ld (0e902h),a		;758c   ; vueltas que lleva el contrario en ese estado: 0xFF
golpe_del_saltador:
	ld a,(0e8ffh)		;758f   ; la y del contrario
	cp 031h		;7592   ; pega al pasar entre 0x31 y 0x48 de alto
	jp c,dibujo_del_saltador		;7594   ; demasiado alto
	ld a,(0e8ffh)		;7597   ; la y del contrario
	cp 049h		;759a   ; mira si es 0x49 o mas
	jp nc,dibujo_del_saltador		;759c   ; demasiado bajo
	ld a,003h		;759f   ; altura 3: por debajo de el
	ld (0e8f1h),a		;75a1   ; la altura del golpe del contrario; 0, no pega: 3
dibujo_del_saltador:
	ld a,(0e8fdh)		;75a4   ; el paso del salto del contrario, o su y por vuelta
	dec a			;75a7
	cp 00dh		;75a8   ; en el suelo o en el aire
	jp nc,saltador_en_el_suelo		;75aa   ; el paso 0
	ld a,001h		;75ad
	jp saltador_dibujo		;75af
saltador_en_el_suelo:
	xor a			;75b2
saltador_dibujo:
	ld l,a			;75b3
	ld h,000h		;75b4
	add hl,hl			;75b6
	ex de,hl			;75b7
	ld a,(0e8fch)		;75b8   ; el paso del contrario, o su x por vuelta
	inc a			;75bb
	rrca			;75bc   ; la mitad
	and 07fh		;75bd   ; 0 o 1
	ld l,a			;75bf
	ld h,000h		;75c0
	add hl,hl			;75c2   ; por 4
	add hl,hl			;75c3
	ld bc,0a347h		;75c4   ; de su tabla
	add hl,bc			;75c7
	add hl,de			;75c8
	ld a,(hl)			;75c9
	inc hl			;75ca
	ld h,(hl)			;75cb
	ld l,a			;75cc
	ld (0e90bh),hl		;75cd   ; guarda el dibujo del contrario
	xor a			;75d0
	ret			;75d1
mueve_clase_3:		; Va y viene pegando
	ld hl,0e3b2h		;75d2   ; cada seis vueltas, menos una por nivel
	ld a,006h		;75d5   ; seis
	sub (hl)			;75d7
	ld b,a			;75d8
	ld a,(0e902h)		;75d9   ; vueltas que lleva el contrario en ese estado
	call divide		;75dc   ; A entre B: el cociente en A y el resto en B
	inc b			;75df
	dec b			;75e0
	jp nz,clase_3_sigue		;75e1   ; aun no
	ld a,(0e8fch)		;75e4   ; el paso del contrario, o su x por vuelta
	inc a			;75e7
	ld (0e8fch),a		;75e8   ; guarda el paso del contrario, o su x por vuelta
	cp 016h		;75eb   ; veintidos pasos
	jp c,clase_3_avanza		;75ed   ; aun quedan pasos
	xor a			;75f0
	ld (0e8fch),a		;75f1   ; el paso del contrario, o su x por vuelta: a cero
clase_3_avanza:
	ld a,(0e903h)		;75f4   ; hacia que lado tiene el contrario al jugador: 1 o -1
	ld (0e905h),a		;75f7   ; guarda lo que se mueve en x
	ld a,(0e8fch)		;75fa   ; el paso del contrario, o su x por vuelta
	cp 010h		;75fd   ; los seis ultimos, hacia atras
	jp c,clase_3_pega		;75ff   ; hacia delante
	ld a,(0e905h)		;7602   ; lo que se mueve en x
	cpl			;7605   ; cambia el signo
	inc a			;7606
	ld (0e905h),a		;7607   ; guarda lo que se mueve en x
clase_3_pega:
	ld a,(0e8fch)		;760a   ; el paso del contrario, o su x por vuelta
	rrca			;760d   ; entre 4
	rrca			;760e
	and 03fh		;760f   ; cuatro pasos pega y cuatro no
	and 001h		;7611   ; uno si y otro no
	ld (0e8f1h),a		;7613   ; guarda la altura del golpe del contrario; 0, no pega
	ld l,a			;7616
	ld h,000h		;7617
	add hl,hl			;7619
	ex de,hl			;761a
	ld a,(0e903h)		;761b   ; hacia que lado tiene el contrario al jugador: 1 o -1
	inc a			;761e
	rrca			;761f   ; la mitad
	and 07fh		;7620   ; 0 o 1
	ld l,a			;7622
	ld h,000h		;7623
	add hl,hl			;7625   ; por 4
	add hl,hl			;7626
	ld bc,0a34fh		;7627   ; de su tabla
	add hl,bc			;762a
	add hl,de			;762b
	ld a,(hl)			;762c
	inc hl			;762d
	ld h,(hl)			;762e
	ld l,a			;762f
	ld (0e90bh),hl		;7630   ; guarda el dibujo del contrario
clase_3_sigue:
	xor a			;7633
	ret			;7634
contrario_golpeado:		; Estado 0x16: sale despedido dieciseis vueltas
	ld a,(0e902h)		;7635   ; vueltas que lleva el contrario en ese estado
	cp 010h		;7638   ; dieciseis
	jp c,contrario_despedido		;763a   ; sigue despedido
	ld a,0ffh		;763d   ; la cuenta vuelve a cero
	ld (0e902h),a		;763f   ; vueltas que lleva el contrario en ese estado: 0xFF
	ld a,(0e8f7h)		;7642   ; la energia del contrario
	or a			;7645   ; mira si es cero
	jp z,contrario_revienta		;7646   ; sin energia: estalla
	ld a,001h		;7649   ; si no, en pie
	jp contrario_cambia		;764b
contrario_revienta:
	ld a,01ah		;764e   ; 0x1A
contrario_cambia:
	ld (0e8f8h),a		;7650   ; el estado del contrario: 0x1A
	jp golpeado_sigue		;7653
contrario_despedido:
	ld a,(0e8fbh)		;7656   ; hacia donde sale despedido el contrario; en el saltador, si salta en corto
	cpl			;7659   ; cambia el signo
	inc a			;765a   ; hacia donde miraba el jugador
	ld (0e905h),a		;765b   ; guarda lo que se mueve en x
	ld a,008h		;765e   ; y hacia abajo, al suelo
	ld (0e906h),a		;7660   ; lo que se mueve en y: 8
	ld hl,0e3b3h		;7663   ; la clase de contrario
	ld l,(hl)			;7666
	ld h,000h		;7667
	add hl,hl			;7669
	ex de,hl			;766a
	ld a,(0e8fbh)		;766b   ; hacia donde sale despedido el contrario; en el saltador, si salta en corto
	inc a			;766e
	rrca			;766f   ; la mitad
	and 07fh		;7670   ; 0 o 1
	ld l,a			;7672
	ld h,000h		;7673
	add hl,hl			;7675   ; por 8
	add hl,hl			;7676
	add hl,hl			;7677
	ld bc,0a357h		;7678   ; su dibujo de caer, por lado y clase
	add hl,bc			;767b
	add hl,de			;767c
	ld a,(hl)			;767d
	inc hl			;767e
	ld h,(hl)			;767f
	ld l,a			;7680
	ld (0e90bh),hl		;7681   ; guarda el dibujo del contrario
golpeado_sigue:
	xor a			;7684
	ret			;7685
contrario_estalla:		; Estado 0x1A: 41 vueltas cambiando de color
	ld a,(0e902h)		;7686   ; vueltas que lleva el contrario en ese estado
	or a			;7689   ; mira si es cero
	jp nz,colores_de_la_explosion		;768a   ; solo la primera vuelta
	ld hl,(0eaf4h)		;768d   ; los efectos pedidos, uno por bit
	ld a,h			;7690
	or 040h		;7691   ; el efecto de la explosion
	ld h,a			;7693
	ld (0eaf4h),hl		;7694   ; guarda los efectos pedidos, uno por bit
colores_de_la_explosion:
	ld a,(0e902h)		;7697   ; vueltas que lleva el contrario en ese estado
	cp 004h		;769a   ; las cuatro primeras, nada
	jp c,explosion_sigue		;769c   ; aun no
	ld hl,00100h		;769f   ; desde el caracter 0x20, los del contrario
colorea_contrario:
	ld a,h			;76a2
	cp 019h		;76a3   ; los tres tercios
	jp nc,mira_fin_de_la_explosion		;76a5   ; los tres tercios
	push hl			;76a8
	ld bc,02000h		;76a9   ; la tabla de colores
	add hl,bc			;76ac
	ld de,00120h		;76ad   ; 36 caracteres
	ld a,(0e902h)		;76b0   ; vueltas que lleva el contrario en ese estado
	and 00fh		;76b3   ; dieciseis colores
	add a,a			;76b5   ; el color de las letras, uno por vuelta
	add a,a			;76b6
	add a,a			;76b7
	add a,a			;76b8
	ld c,a			;76b9
	call rellena_vram		;76ba   ; DE bytes de valor C desde HL
	pop hl			;76bd
	ld bc,00800h		;76be
	add hl,bc			;76c1
	jp colorea_contrario		;76c2   ; y otra vuelta
mira_fin_de_la_explosion:
	ld a,(0e902h)		;76c5   ; vueltas que lleva el contrario en ese estado
	cp 029h		;76c8   ; 41 vueltas
	jp c,explosion_sigue		;76ca   ; aun no
	call borra_contrario		;76cd   ; lo borra
	ld a,001h		;76d0   ; 1: vencido
	ret			;76d2
explosion_sigue:
	xor a			;76d3
	ret			;76d4
contrario_cae_fuera:		; Estado 0x18: cae al vacio
	ld hl,0e3b3h		;76d5   ; la clase de contrario
	ld l,(hl)			;76d8
	ld h,000h		;76d9
	add hl,hl			;76db
	ex de,hl			;76dc
	ld a,(0e8fbh)		;76dd   ; hacia donde sale despedido el contrario; en el saltador, si salta en corto
	inc a			;76e0
	rrca			;76e1   ; la mitad
	and 07fh		;76e2   ; 0 o 1
	ld l,a			;76e4
	ld h,000h		;76e5
	add hl,hl			;76e7   ; por 8
	add hl,hl			;76e8
	add hl,hl			;76e9
	ld bc,0a357h		;76ea   ; el mismo dibujo que golpeado
	add hl,bc			;76ed
	add hl,de			;76ee
	ld a,(hl)			;76ef
	inc hl			;76f0
	ld h,(hl)			;76f1
	ld l,a			;76f2
	ld (0e90bh),hl		;76f3   ; guarda el dibujo del contrario
	ld a,(0e902h)		;76f6   ; vueltas que lleva el contrario en ese estado
	ld c,a			;76f9
	ld de,0e8ffh		;76fa   ; la y del contrario
	ld hl,0e8feh		;76fd   ; la x del contrario
	call cae_al_vacio		;7700   ; trece vueltas cayendo
	ret			;7703

; ----------------------------------------------------------------------
; DATOS txt_ganaste
;   0x7704..0x770e  (10 bytes)
DATA_txt_ganaste:
	defb 059h,04fh,055h,020h,057h,049h,04eh,021h,021h,000h	; 7704  YOU WIN!!.

; ======================================================================
; CODIGO 0x770e..0x7849  (315 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== EL BUCLE DE LA PELEA =====
; ----------------------------------------------------------------------
pelea:		; La base entera: un contrario tras otro. Devuelve 1, caido fuera; 2, base ganada; 4, sin vidas; 5, el juego acabado
	call prepara_pelea		;770e   ; el pasillo
	xor a			;7711
	ld (0eafah),a		;7712   ; los efectos de la pelea
	ld e,001h		;7715
	ld a,0e2h		;7717   ; pantalla encendida
	call pon_registro		;7719   ; el registro A del VDP, con el valor E
	ld a,003h		;771c   ; la musica de la pelea
	ld (0eafdh),a		;771e   ; la musica pedida: 3
vuelta_de_la_pelea:
	xor a			;7721
	ld (0e397h),a		;7722   ; interrupciones desde la ultima vuelta: a cero
	call teclas_escondidas		;7725   ; la pausa y las teclas escondidas
	ld hl,0e910h		;7728   ; el chispazo del contrario
	call parpadea_chispazo		;772b   ; el chispazo HL: quita el sprite, y lo pinta otra vez si le quedan vueltas
	ld hl,0e919h		;772e   ; el del jugador
	call parpadea_chispazo		;7731   ; el chispazo HL: quita el sprite, y lo pinta otra vez si le quedan vueltas
	call mueve_al_jugador		;7734   ; el jugador
	or a			;7737
	jp z,le_toca_al_contrario		;7738   ; aguanta
	call sin_objetos		;773b   ; vencido: fuera todos los objetos
	ld a,0ffh		;773e   ; y una vida menos
	call suma_vidas		;7740   ; A vidas mas (255 quita una)
	or a			;7743
	jp nz,sigue_vivo		;7744   ; queda alguna
	ld a,004h		;7747   ; 4: no quedaban
	ret			;7749
sigue_vivo:
	ld a,(0e39bh)		;774a   ; la y del jugador
	cp 061h		;774d   ; se ha caido fuera del pasillo
	jp c,se_repone		;774f   ; le han vencido en pie
	ld a,001h		;7752   ; 1: vuelve al vuelo, con la base sin ganar
	ret			;7754
se_repone:
	call marcador_de_la_pelea		;7755   ; el marcador
	ld hl,000ffh		;7758   ; un momento parado
	call retardo		;775b   ; A vueltas de 256
	call jugador_entero		;775e   ; y sigue contra el mismo contrario, con la energia entera
le_toca_al_contrario:
	call mueve_al_contrario		;7761   ; devuelve 1 si el contrario ha caido
	or a			;7764
	jp z,mira_golpes		;7765   ; aguanta
	ld a,(0e3b3h)		;7768   ; la clase de contrario
	cp 005h		;776b   ; clases 0 a 3
	jp c,contrario_vencido		;776d   ; es un robot
	call deshace_la_mole		;7770   ; la mole se deshace
	ld hl,02710h		;7773   ; un millon de puntos
	call suma_puntos		;7776   ; HL, en centenas
	ld c,000h		;7779   ; los 64 primeros sprites, fuera
	ld de,00100h		;777b   ; 256 bytes: las dos tablas
	ld hl,01b00h		;777e   ; la tabla de sprites
	call rellena_vram		;7781   ; DE bytes de valor C desde HL
	ld c,0a1h		;7784   ; amarillo oscuro
	push bc			;7786
	ld c,008h		;7787   ; fila 8, columna 10
	ld e,00ah		;7789
	ld hl,07704h		;778b   ; "YOU WIN!!"
	call escribe_texto		;778e   ; el texto HL en la columna E, fila C, del color de la pila
	pop bc			;7791
	ld hl,00000h		;7792   ; 65.536 vueltas
musica_del_final:
	dec hl			;7795
	ld a,l			;7796
	or h			;7797
	jp z,calla_del_todo		;7798   ; se acabo
	ld a,005h		;779b   ; la musica de ganar, una y otra vez
	ld (0eafdh),a		;779d   ; la musica pedida: 5
	push hl			;77a0
	call ultima_tecla		;77a1   ; lo que se pulse aqui se tira
	pop hl			;77a4
	jp musica_del_final		;77a5   ; y otra vuelta
calla_del_todo:
	xor a			;77a8
	ld (0eafdh),a		;77a9   ; la musica pedida: a cero
espera_tecla:
	call ultima_tecla		;77ac   ; hasta que se pulse una tecla
	or a			;77af
	jp z,espera_tecla		;77b0   ; sin prisa
	ld a,005h		;77b3   ; 5: el juego acabado
	ret			;77b5
contrario_vencido:
	ld a,(0e3b2h)		;77b6   ; el nivel del contrario
	inc a			;77b9   ; mil puntos por el nivel mas uno
	ld l,a			;77ba
	ld h,000h		;77bb
	add hl,hl			;77bd
	ld c,l			;77be
	ld b,h			;77bf
	add hl,hl			;77c0   ; por 4
	add hl,hl			;77c1
	add hl,bc			;77c2   ; por diez
	call suma_puntos		;77c3   ; HL, en centenas
	ld a,(0e3b4h)		;77c6   ; los contrarios que quedan
	dec a			;77c9   ; uno menos
	ld (0e3b4h),a		;77ca   ; guarda los contrarios que quedan
	or a			;77cd
	jp nz,el_siguiente		;77ce   ; quedan mas
	call elige_objeto		;77d1   ; elige un objeto
	ld a,(0e3a0h)		;77d4   ; si es la base final
	or a			;77d7   ; mira si es cero
	jp nz,sale_la_mole		;77d8   ; en la base final aun falta la mole
	ld a,002h		;77db   ; 2: base ganada
	ret			;77dd
sale_la_mole:
	call prepara_mole		;77de   ; la mole: cambia la pantalla y sube hasta ella
	jp mira_golpes		;77e1
el_siguiente:
	call pasa_al_siguiente		;77e4   ; el contrario siguiente
mira_golpes:
	call mira_caidas_y_golpes		;77e7   ; los golpes y las caidas
	call lee_postura		;77ea   ; lo que pide el mando
	ld (0e8f0h),a		;77ed   ; guarda la postura que pide el mando
	or a			;77f0
	jp z,mira_fondo		;77f1   ; nada
	ld a,(0e399h)		;77f4   ; el estado del jugador
	sub 004h		;77f7   ; solo se atiende en guardia o andando (estados 4 a 6)
	cp 003h		;77f9
	jp nc,mira_fondo		;77fb   ; esta en otra cosa
	ld hl,0e399h		;77fe   ; el estado del jugador
	ld a,(0e8f0h)		;7801   ; la postura que pide el mando
	cp (hl)			;7804
	jp z,mira_fondo		;7805   ; ya esta en eso
	ld a,(0e8f0h)		;7808   ; la postura que pide el mando
	ld (0e399h),a		;780b   ; guarda el estado del jugador
	xor a			;780e
	ld (0e39eh),a		;780f   ; vueltas que lleva el jugador en ese estado: a cero
mira_fondo:
	ld a,(0e8f6h)		;7812   ; lo que hay que correr el fondo
	or a			;7815   ; mira si es cero
	jp z,espera_en_la_pelea		;7816   ; no hay que correrlo
	ld a,(0e8f6h)		;7819   ; lo que hay que correr el fondo
	call corre_juntas		;781c   ; corre las juntas
	xor a			;781f
	ld (0e8f6h),a		;7820   ; lo que hay que correr el fondo: a cero
espera_en_la_pelea:
	ld a,(0e397h)		;7823   ; interrupciones desde la ultima vuelta
	cp 001h		;7826   ; una interrupcion por vuelta como poco
	jp c,espera_en_la_pelea		;7828   ; aun no
	ld hl,0e396h		;782b   ; la cuenta que hace de azar
	inc (hl)			;782e   ; uno mas
	ld a,(hl)			;782f   ; cada 64 vueltas...
	dec a			;7830
	and 03fh		;7831
	jp nz,vuelta_de_la_pelea		;7833   ; y vuelta a empezar
	ld e,001h		;7836   ; ...un punto de energia para el jugador...
	ld hl,0e398h		;7838   ; la energia del jugador
	call suma_energia		;783b   ; E mas a la energia HL, entre 0 y 63, y repinta las barras
	ld e,001h		;783e   ; ...y otro para el contrario
	ld hl,0e8f7h		;7840   ; la energia del contrario
	call suma_energia		;7843   ; E mas a la energia HL, entre 0 y 63, y repinta las barras
	jp vuelta_de_la_pelea		;7846   ; y otra vuelta

; ----------------------------------------------------------------------
; DATOS txt_elige
;   0x7849..0x7856  (13 bytes)
DATA_txt_elige:
	defb 053h,045h,04ch,045h,043h,054h,020h,049h,054h,045h,04dh,053h,000h	; 7849  SELECT ITEMS.

; ======================================================================
; CODIGO 0x7856..0x7948  (242 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== ELEGIR OBJETO =====
; ----------------------------------------------------------------------
elige_objeto:		; Tres para escoger, con arriba, abajo y el boton
	call pinta_marco		;7856   ; el marco
	call pinta_objetos		;7859   ; los que ya se llevan
	ld c,0a1h		;785c   ; amarillo oscuro
	push bc			;785e
	ld c,003h		;785f   ; fila 3, columna 10
	ld e,00ah		;7861
	ld hl,07849h		;7863   ; "SELECT ITEMS"
	call escribe_texto		;7866   ; el texto HL en la columna E, fila C, del color de la pila
	pop bc			;7869
	ld l,003h		;786a   ; tres nombres
nombre_del_objeto:
	dec l			;786c
	ld a,l			;786d
	inc a			;786e
	jp z,elige_desde_el_primero		;786f   ; ya estan los tres
	ld a,l			;7872
	ld e,0f1h		;7873   ; en blanco
	push hl			;7875
	call escribe_objeto		;7876   ; el objeto que se ofrece en el sitio A, de color E
	pop hl			;7879
	jp nombre_del_objeto		;787a   ; y otra vuelta
elige_desde_el_primero:
	ld l,000h		;787d   ; el de arriba
	ld a,l			;787f
	ld (0e92fh),a		;7880   ; guarda el objeto senalado
	ld a,l			;7883
	ld (0e930h),a		;7884   ; guarda el que estaba senalado
	ld (0e931h),a		;7887   ; guarda lo ultimo que marcaba el mando
cambia_de_objeto:
	ld a,(0e930h)		;788a   ; el que estaba, en blanco
	ld e,0f1h		;788d
	call escribe_objeto		;788f   ; el objeto que se ofrece en el sitio A, de color E
	ld a,(0e92fh)		;7892   ; el objeto senalado
	ld b,003h		;7895   ; de 0 a 2, dando la vuelta
	call divide		;7897   ; A entre B: el cociente en A y el resto en B
	ld a,b			;789a
	ld (0e92fh),a		;789b   ; guarda el objeto senalado
	ld (0e930h),a		;789e   ; guarda el que estaba senalado
	ld e,081h		;78a1   ; el nuevo, en rojo
	call escribe_objeto		;78a3   ; el objeto que se ofrece en el sitio A, de color E
espera_eleccion:
	call lee_direccion		;78a6   ; solo cuenta si el mando cambia
	ld hl,(0e931h)		;78a9   ; lo ultimo que marcaba el mando
	cp l			;78ac
	jp nz,mira_el_mando		;78ad   ; ha cambiado
	call lee_boton		;78b0   ; el boton: mando 2, mando 1 o la barra
	or a			;78b3   ; sin boton
	jp z,espera_eleccion		;78b4   ; sin boton
	ld hl,(0e92fh)		;78b7   ; el objeto senalado
	ld h,000h		;78ba
	ld bc,0e3ach		;78bc   ; uno de los tres
	add hl,bc			;78bf
	ld a,(hl)			;78c0
	call coge_objeto		;78c1   ; se lo queda
	ld hl,(0eaf4h)		;78c4   ; los efectos pedidos, uno por bit
	ld a,l			;78c7   ; el efecto
	or 004h		;78c8
	ld l,a			;78ca
	ld (0eaf4h),hl		;78cb   ; guarda los efectos pedidos, uno por bit
	ret			;78ce
mira_el_mando:
	ld (0e931h),a		;78cf   ; guarda lo ultimo que marcaba el mando
	cp 001h		;78d2   ; arriba
	jp nz,mira_abajo		;78d4   ; no
	ld hl,(0e92fh)		;78d7   ; el objeto senalado
	dec l			;78da   ; el de arriba
	ld a,l			;78db
	ld (0e92fh),a		;78dc   ; guarda el objeto senalado
	jp cambia_de_objeto		;78df   ; y otra vuelta
mira_abajo:
	cp 005h		;78e2   ; abajo
	jp nz,cambia_de_objeto		;78e4   ; ni arriba ni abajo
	ld hl,(0e92fh)		;78e7   ; el objeto senalado
	inc l			;78ea   ; el de abajo
	ld a,l			;78eb
	ld (0e92fh),a		;78ec   ; guarda el objeto senalado
	jp cambia_de_objeto		;78ef   ; y otra vuelta

; ----------------------------------------------------------------------
; ===== EL FINAL =====
; ----------------------------------------------------------------------
prepara_mole:		; La mole: cambia la pantalla y sube hasta ella
	ld a,005h		;78f2   ; clase 5
	ld (0e3b3h),a		;78f4   ; la clase de contrario: 5
	call prepara_pelea		;78f7
	ld a,060h		;78fa   ; en el suelo
	ld (0e39bh),a		;78fc   ; la y del jugador: 0x60
	call pinta_jugador_pelea		;78ff
	ld e,001h		;7902   ; pantalla encendida
	ld a,0e2h		;7904
	call pon_registro		;7906   ; el registro A del VDP, con el valor E
	ld a,064h		;7909   ; cien pasos
sube_hasta_la_mole:
	dec a			;790b
	ld (0e932h),a		;790c   ; guarda los pasos que faltan
	inc a			;790f
	jp z,mole_a_la_vista		;7910   ; ya ha subido
	ld a,001h		;7913   ; un caracter del fondo por paso
	call corre_juntas		;7915   ; corre las vigas del techo y del suelo: a la izquierda si A es positivo, a la derecha si no
	ld hl,(0e932h)		;7918   ; los pasos que faltan
	ld a,l			;791b
	ld h,l			;791c
	push hl			;791d
	cp 032h		;791e   ; los cincuenta ultimos...
	jp nc,sube_paso		;7920   ; aun va deprisa
	ld a,032h		;7923   ; ...cada vez mas despacio
	sub l			;7925   ; cincuenta menos lo que falta
	call retardo		;7926   ; A vueltas de 256
sube_paso:
	pop af			;7929
	jp sube_hasta_la_mole		;792a   ; y otra vuelta
mole_a_la_vista:
	call pinta_mole		;792d   ; pinta la mole
	ld a,001h		;7930   ; en pie
	ld (0e8f8h),a		;7932   ; el estado del contrario: 1
	ld a,012h		;7935   ; arriba
	ld (0e8ffh),a		;7937   ; la y del contrario: 0x12
	ld a,078h		;793a   ; en el centro
	ld (0e8feh),a		;793c   ; la x del contrario: 0x78
	ld a,001h		;793f   ; hacia abajo y hacia la derecha
	ld (0e8fdh),a		;7941   ; el paso del salto del contrario, o su y por vuelta: 1
	ld (0e8fch),a		;7944   ; el paso del contrario, o su x por vuelta: 1
	ret			;7947

; ----------------------------------------------------------------------
; DATOS txt_objetos_punteros
;   0x7948..0x795c  (20 bytes)
DATA_txt_objetos_punteros:
	defw 0795ch,07968h,07972h,07981h,0798dh,07999h,079a5h,079afh,079bbh,079c6h	; 7948

; ----------------------------------------------------------------------
; DATOS txt_objetos: Los nombres de los diez
;   0x795c..0x79d1  (117 bytes)
DATA_txt_objetos:
	defb 048h,02eh,053h,02eh,020h,043h,041h,04eh,04eh,04fh,04eh,000h	; 795c  H.S. CANNON.
	defb 057h,049h,044h,045h,020h,042h,045h,041h,04dh,000h	; 7968  WIDE BEAM.
	defb 042h,041h,04ch,04ch,049h,053h,054h,049h,043h,020h,042h,04fh,04dh,042h,000h	; 7972  BALLISTIC BOMB.
	defb 032h,044h,020h,053h,055h,042h,020h,042h,045h,041h,04dh,000h	; 7981  2D SUB BEAM.
	defb 035h,044h,020h,053h,055h,042h,020h,042h,045h,041h,04dh,000h	; 798d  5D SUB BEAM.
	defb 037h,044h,020h,053h,055h,042h,020h,042h,045h,041h,04dh,000h	; 7999  7D SUB BEAM.
	defb 048h,059h,050h,045h,052h,020h,04ah,045h,054h,000h	; 79a5  HYPER JET.
	defb 041h,043h,043h,045h,04ch,045h,052h,041h,054h,04fh,052h,000h	; 79af  ACCELERATOR.
	defb 053h,04fh,04ch,049h,044h,020h,042h,04fh,044h,059h,000h	; 79bb  SOLID BODY.
	defb 053h,055h,050h,045h,052h,020h,047h,045h,041h,052h,000h	; 79c6  SUPER GEAR.

; ======================================================================
; CODIGO 0x79d1..0x7b4d  (380 bytes)
; ======================================================================


escribe_objeto:		; El objeto que se ofrece en el sitio A, de color E
	ld c,e			;79d1
	push bc			;79d2
	ld l,a			;79d3
	ld h,000h		;79d4
	ld bc,0e3ach		;79d6   ; el primer objeto que se ofrece
	add hl,bc			;79d9
	ld l,(hl)			;79da
	ld h,000h		;79db
	add hl,hl			;79dd   ; un puntero por nombre
	ld bc,07948h		;79de   ; txt objetos punteros
	add hl,bc			;79e1
	push af			;79e2
	ld a,(hl)			;79e3
	inc hl			;79e4
	ld h,(hl)			;79e5
	ld l,a			;79e6
	pop af			;79e7
	add a,004h		;79e8   ; de la fila 4 a la 6
	ld c,a			;79ea
	ld e,009h		;79eb   ; columna 9
	call escribe_texto		;79ed   ; el texto HL en la columna E, fila C, del color de la pila
	pop bc			;79f0
	ret			;79f1
suma_energia:		; E mas a la energia HL, entre 0 y 63, y repinta las barras
	ld a,(hl)			;79f2
	or a			;79f3
	jp z,energia_lista		;79f4   ; a cero ya no sube
	ld a,(hl)			;79f7
	add a,e			;79f8
	ld (hl),a			;79f9
	and 080h		;79fa   ; por debajo de cero
	jp z,mira_tope		;79fc
	xor a			;79ff
	ld (hl),a			;7a00
	jp energia_lista		;7a01
mira_tope:
	ld a,(hl)			;7a04
	cp 040h		;7a05   ; el tope: 63
	jp c,energia_lista		;7a07
	ld a,03fh		;7a0a   ; se queda en 63
	ld (hl),a			;7a0c
energia_lista:
	call pinta_energias		;7a0d
	ret			;7a10
pasa_al_siguiente:		; Corre el fondo hasta el contrario siguiente
	ld hl,0e8f5h		;7a11   ; la x de la ventana sobre el pasillo
	ld a,(0e39ah)		;7a14   ; la x del jugador
	and 0feh		;7a17   ; x par
	ld (0e39ah),a		;7a19   ; guarda la x del jugador
	sub (hl)			;7a1c   ; donde esta en la ventana
	ld l,a			;7a1d
	ld a,l			;7a1e
	cp 008h		;7a1f   ; a 8 del borde como poco
	jp nc,mira_borde_derecho		;7a21   ; no esta en el borde izquierdo
	ld l,008h		;7a24   ; ocho
	jp recoloca		;7a26
mira_borde_derecho:
	ld a,l			;7a29
	cp 02dh		;7a2a   ; y a 0x2C como mucho
	jp c,recoloca		;7a2c   ; no esta en el derecho
	ld l,02ch		;7a2f   ; 0x2C
recoloca:
	ld a,(0e8f5h)		;7a31   ; la x de la ventana sobre el pasillo
	add a,l			;7a34
	ld (0e39ah),a		;7a35   ; guarda la x del jugador
	ld a,(0e8f5h)		;7a38   ; la x de la ventana sobre el pasillo
	cp 060h		;7a3b   ; hacia el lado donde haya mas sitio
	jp nc,hacia_la_izquierda		;7a3d   ; hay mas sitio a la izquierda
	ld hl,00001h		;7a40
	jp pon_el_paso		;7a43
hacia_la_izquierda:
	ld hl,00000h		;7a46
pon_el_paso:
	add hl,hl			;7a49   ; 0 o 1, a -2 o 2
	add hl,hl			;7a4a
	dec l			;7a4b
	dec l			;7a4c
	ld e,l			;7a4d
corre_un_paso:
	ld a,e			;7a4e
	ld b,a			;7a4f
	add a,a			;7a50   ; por nueve
	add a,a			;7a51
	add a,a			;7a52
	add a,b			;7a53
	ld b,a			;7a54
	ld a,01ah		;7a55   ; 0x1A: el centro
	sub b			;7a57   ; 0x1A menos 18, u 0x1A mas 18: el sitio del jugador
	ld b,a			;7a58
	ld hl,0e8f5h		;7a59   ; la x de la ventana sobre el pasillo
	ld a,(0e39ah)		;7a5c   ; la x del jugador
	sub (hl)			;7a5f
	cp b			;7a60
	jp z,llega_el_siguiente		;7a61   ; ya ha llegado
	ld a,e			;7a64
	push de			;7a65
	call corre_juntas		;7a66   ; corre las juntas
	ld a,(0e8f5h)		;7a69   ; la x de la ventana sobre el pasillo
	pop de			;7a6c
	add a,e			;7a6d
	ld (0e8f5h),a		;7a6e   ; guarda la x de la ventana sobre el pasillo
	push de			;7a71
	call borra_jugador		;7a72   ; y al jugador con ellos
	call pinta_jugador_pelea		;7a75
	pop de			;7a78
	jp corre_un_paso		;7a79   ; y otra vuelta
llega_el_siguiente:
	ld a,(0e3a0h)		;7a7c   ; si es la base final
	or a			;7a7f   ; solo en la base final...
	jp z,marcador_y_contrario		;7a80   ; en las bases normales, siempre la misma
	ld hl,0e3b3h		;7a83   ; la clase de contrario
	inc (hl)			;7a86   ; ...cada contrario es de la clase siguiente
marcador_y_contrario:
	call marcador_de_la_pelea		;7a87
	call contrario_nuevo		;7a8a
	ret			;7a8d
prepara_pelea:
	call limpia_pantalla		;7a8e   ; la pantalla en blanco
	call carga_dibujos_de_la_pelea		;7a91   ; los dibujos de la pelea
	call marcador_de_la_pelea		;7a94   ; el marcador
	call pinta_pasillo		;7a97   ; las vigas y sus juntas
	ld a,060h		;7a9a   ; la ventana, en medio
	ld (0e8f5h),a		;7a9c   ; la x de la ventana sobre el pasillo: 0x60
	add a,008h		;7a9f   ; ocho mas a la derecha
	ld (0e39ah),a		;7aa1   ; guarda la x del jugador
	ld (0e39ch),a		;7aa4   ; guarda la x donde esta pintado el jugador
	ld a,001h		;7aa7   ; mira a la derecha
	ld (0e39fh),a		;7aa9   ; hacia donde va o mira el jugador: 1
	ld a,010h		;7aac   ; cae desde arriba
	ld (0e39bh),a		;7aae   ; la y del jugador: 0x10
	ld (0e39dh),a		;7ab1   ; la y donde esta pintado el jugador: 0x10
	xor a			;7ab4   ; el resto, a cero
	ld (0e39eh),a		;7ab5   ; vueltas que lleva el jugador en ese estado: a cero
	ld (0e396h),a		;7ab8   ; la cuenta que hace de azar: a cero
	ld (0e8f6h),a		;7abb   ; lo que hay que correr el fondo: a cero
	ld (0e911h),a		;7abe   ; lo que le queda al chispazo del contrario: a cero
	ld (0e910h),a		;7ac1   ; el chispazo sobre el contrario: a cero
	ld (0e92eh),a		;7ac4   ; si acaba de haber un golpe: a cero
	ld hl,0a778h		;7ac7   ; esta direccion quiere decir "nada pintado"
	ld (0e909h),hl		;7aca   ; guarda el dibujo del jugador que esta pintado
	ld a,004h		;7acd   ; el segundo chispazo, en el sprite siguiente
	ld (0e919h),a		;7acf   ; el chispazo sobre el jugador: 4
	call jugador_entero		;7ad2
	call contrario_nuevo		;7ad5
	ret			;7ad8
jugador_entero:
	ld a,00ah		;7ad9   ; 10: cayendo
	ld (0e399h),a		;7adb   ; el estado del jugador: 0x0A
	ld a,03fh		;7ade   ; 63 de energia
	ld (0e398h),a		;7ae0   ; la energia del jugador: 0x3F
	call pinta_energias		;7ae3
	ret			;7ae6
contrario_nuevo:
	call prepara_espejos		;7ae7   ; sus dibujos en espejo
	ld a,060h		;7aea   ; en el suelo
	ld (0e8ffh),a		;7aec   ; la y del contrario: 0x60
	ld (0e901h),a		;7aef   ; la y donde esta pintado el contrario: 0x60
	ld hl,0e8f5h		;7af2   ; la x de la ventana sobre el pasillo
	ld a,(0e39ah)		;7af5   ; la x del jugador
	sub (hl)			;7af8
	cp 02ch		;7af9   ; el jugador esta a la derecha
	jp nz,contrario_a_la_derecha		;7afb   ; lo tiene a la izquierda
	ld hl,00001h		;7afe
	jp pon_contrario		;7b01
contrario_a_la_derecha:
	ld hl,00000h		;7b04
pon_contrario:
	add hl,hl			;7b07   ; a 0x2C o a 0x08 de la ventana
	add hl,hl			;7b08
	ld c,l			;7b09
	ld b,h			;7b0a
	add hl,hl			;7b0b   ; por 8
	add hl,hl			;7b0c
	add hl,hl			;7b0d
	add hl,bc			;7b0e
	ld bc,0002ch		;7b0f   ; 0x2C...
	ld a,c			;7b12
	sub l			;7b13   ; ...o 0x24 menos
	ld l,a			;7b14
	ld a,b			;7b15
	sbc a,h			;7b16
	ld h,a			;7b17
	ld a,(0e8f5h)		;7b18   ; la x de la ventana sobre el pasillo
	ld c,a			;7b1b
	ld b,000h		;7b1c
	add hl,bc			;7b1e
	ld a,l			;7b1f
	ld (0e8feh),a		;7b20   ; guarda la x del contrario
	ld (0e900h),a		;7b23   ; guarda la x donde esta pintado el contrario
	ld a,03fh		;7b26   ; 63 de energia
	ld (0e8f7h),a		;7b28   ; la energia del contrario: 0x3F
	call pinta_energias		;7b2b
	xor a			;7b2e   ; el resto, a cero
	ld (0e8fdh),a		;7b2f   ; el paso del salto del contrario, o su y por vuelta: a cero
	ld (0e8fch),a		;7b32   ; el paso del contrario, o su x por vuelta: a cero
	ld (0e91ah),a		;7b35   ; lo que le queda al chispazo del jugador: a cero
	ld (0e902h),a		;7b38   ; vueltas que lleva el contrario en ese estado: a cero
	ld (0e8fah),a		;7b3b   ; si el contrario retrocede: a cero
	ld hl,0a778h		;7b3e   ; la explosion y el chispazo, grandes
	ld (0e90dh),hl		;7b41   ; guarda el dibujo del contrario que esta pintado
	ld a,001h		;7b44
	ld (0e903h),a		;7b46   ; en pie
	ld (0e8f8h),a		;7b49   ; el estado del contrario: 1
	ret			;7b4c

; ----------------------------------------------------------------------
; DATOS txt_nombres: "#ROID" y "BALGOS"
;   0x7b4d..0x7b62  (21 bytes)
DATA_txt_nombres:
	defb 023h,052h,04fh,049h,044h,020h,020h,020h,020h,020h,020h,020h,020h,000h	; 7b4d  #ROID        .
	defb 042h,041h,04ch,047h,04fh,053h,000h	; 7b5b

; ======================================================================
; CODIGO 0x7b62..0x7b82  (32 bytes)
; ======================================================================


marcador_de_la_pelea:
	call pinta_ronda_y_puntos		;7b62   ; ronda, puntos y vidas
	ld c,081h		;7b65   ; rojo
	push bc			;7b67
	ld c,016h		;7b68   ; fila 22
	ld e,001h		;7b6a
	ld hl,07b4dh		;7b6c   ; "#ROID": el signo # es el dibujo de una alfa
	call escribe_texto		;7b6f   ; el texto HL en la columna E, fila C, del color de la pila
	pop bc			;7b72
	ld c,0f1h		;7b73   ; blanco
	push bc			;7b75
	ld c,017h		;7b76   ; fila 23
	ld e,001h		;7b78
	ld hl,07b5bh		;7b7a   ; "BALGOS"
	call escribe_texto		;7b7d   ; el texto HL en la columna E, fila C, del color de la pila
	pop bc			;7b80
	ret			;7b81

; ----------------------------------------------------------------------
; DATOS filas_del_pasillo: El caracter de cada fila de la pelea: el fondo, las
;   vigas del techo y del suelo
;   0x7b82..0x7b9a  (24 bytes)
DATA_filas_del_pasillo:
	defb 00ah,006h,00ah,006h,00eh,00dh,00ch,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,00dh,00eh,006h,00ah,000h,000h	; 7b82  ........................

; ----------------------------------------------------------------------
; DATOS dibujos_de_chispazo
;   0x7b9a..0x7b9c  (2 bytes)
DATA_dibujos_de_chispazo:
	defb 030h,034h	; 7b9a

; ======================================================================
; CODIGO 0x7b9c..0x7e74  (728 bytes)
; ======================================================================


pinta_marco:		; El marco de elegir objeto
	ld e,002h		;7b9c   ; desde la fila 2
marco_fila:
	ld a,e			;7b9e
	cp 008h		;7b9f   ; hasta la 7
	ret nc			;7ba1   ; ya estan las filas
	ld a,007h		;7ba2   ; desde la columna 7
marco_columna:
	cp 018h		;7ba4   ; hasta la 23
	jp nc,marco_fila_siguiente		;7ba6
	ld (0eac5h),a		;7ba9   ; guarda la columna del marco
	push af			;7bac
	ld a,e			;7bad
	cp 002h		;7bae   ; arriba
	jp z,marco_borde		;7bb0   ; borde
	ld a,e			;7bb3
	cp 007h		;7bb4
	jp z,marco_borde		;7bb6   ; abajo
	ld a,(0eac5h)		;7bb9   ; la columna del marco
	cp 007h		;7bbc   ; mira si es 7
	jp z,marco_borde		;7bbe   ; izquierda
	cp 017h		;7bc1
	jp nz,marco_dentro		;7bc3   ; derecha
marco_borde:
	ld hl,00055h		;7bc6   ; azul
	jp marco_casilla		;7bc9
marco_dentro:
	ld hl,00011h		;7bcc   ; negro
marco_casilla:
	push hl			;7bcf
	ld a,(0eac5h)		;7bd0   ; la columna del marco
	ld c,020h		;7bd3   ; un espacio de ese color
	ld hl,0eac6h		;7bd5   ; la fila del marco
	ld (hl),e			;7bd8
	call pinta_letra		;7bd9   ; el caracter C en la columna A, fila E, de color el que va en la pila
	pop bc			;7bdc
	pop af			;7bdd
	inc a			;7bde
	ld hl,0eac6h		;7bdf   ; la fila del marco
	ld e,(hl)			;7be2
	jp marco_columna		;7be3   ; y otra vuelta
marco_fila_siguiente:
	inc e			;7be6
	jp marco_fila		;7be7   ; y otra vuelta
espejo_de_dibujo:		; Un dibujo de 6 x 6 caracteres de HL, en espejo, en DE
	ld bc,00190h		;7bea   ; 400 bytes: mas de lo que ocupa ninguno
	push hl			;7bed
	push de			;7bee
	push hl			;7bef
	call copia_memoria		;7bf0   ; copia marcas y colores
	pop hl			;7bf3
	ld bc,00024h		;7bf4   ; 36 marcas
	add hl,bc			;7bf7
	ld c,l			;7bf8
	ld b,h			;7bf9
	pop de			;7bfa
	ld hl,00024h		;7bfb
	add hl,de			;7bfe
	ld (0eac9h),hl		;7bff   ; guarda donde va el dibujo en espejo
	xor a			;7c02
	pop hl			;7c03
espejo_caracter:
	cp 024h		;7c04   ; treinta y seis
	ret nc			;7c06   ; ya estan los 36
	push af			;7c07
	ld a,(hl)			;7c08
	ld (0eac7h),hl		;7c09   ; guarda las marcas del dibujo
	or a			;7c0c
	jp z,espejo_caracter_siguiente		;7c0d   ; este esta vacio
	xor a			;7c10
espejo_fila:
	cp 008h		;7c11   ; ocho filas
	jp nc,espejo_caracter_siguiente		;7c13
	push af			;7c16
	ld a,(bc)			;7c17
	push bc			;7c18
	ld l,000h		;7c19
	ld e,001h		;7c1b   ; el punto de la derecha
	ld c,080h		;7c1d   ; y el de la izquierda
espejo_punto:
	push af			;7c1f
	and c			;7c20
	jp z,espejo_punto_siguiente		;7c21   ; apagado
	ld a,l			;7c24
	or e			;7c25
	ld l,a			;7c26
espejo_punto_siguiente:
	ld a,c			;7c27
	rrca			;7c28   ; la mitad
	and 07fh		;7c29   ; el punto siguiente
	ld c,a			;7c2b
	ld a,e			;7c2c
	add a,a			;7c2d
	ld e,a			;7c2e
	pop af			;7c2f
	inc c			;7c30
	dec c			;7c31
	jp nz,espejo_punto		;7c32
	ld a,l			;7c35
	ld hl,(0eac9h)		;7c36   ; donde va el dibujo en espejo
	ld (hl),a			;7c39
	inc hl			;7c3a
	ld (0eac9h),hl		;7c3b   ; guarda donde va el dibujo en espejo
	pop bc			;7c3e
	inc bc			;7c3f
	pop af			;7c40
	inc a			;7c41
	jp espejo_fila		;7c42   ; y otra vuelta
espejo_caracter_siguiente:
	pop af			;7c45
	inc a			;7c46
	ld hl,(0eac7h)		;7c47   ; las marcas del dibujo
	inc hl			;7c4a
	jp espejo_caracter		;7c4b   ; y otra vuelta
pinta_energias:
	ld a,(0e398h)		;7c4e   ; la del jugador, fila 22
	ld e,a			;7c51
	ld a,016h		;7c52   ; fila 22
	call pinta_energia		;7c54   ; la barra de energia: valor E, en la fila A
	ld a,(0e8f7h)		;7c57   ; la del contrario, fila 23
	ld e,a			;7c5a
	ld a,017h		;7c5b   ; fila 23
	call pinta_energia		;7c5d   ; la barra de energia: valor E, en la fila A
	ret			;7c60
deshace_la_mole:		; Doscientas veces, colores al paso
	ld c,000h		;7c61
mole_color:
	ld a,c			;7c63
	cp 0c8h		;7c64   ; doscientas
	jp nc,borra_la_mole		;7c66   ; ya esta
	ld hl,04000h		;7c69   ; el efecto de la explosion, sin parar
	ld (0eaf4h),hl		;7c6c   ; guarda los efectos pedidos, uno por bit
	ld hl,00340h		;7c6f   ; sus caracteres, desde el 0x68
mole_color_tercio:
	ld a,h			;7c72   ; los tres tercios
	cp 018h		;7c73
	jp nc,mole_color_siguiente		;7c75   ; los tres tercios
	push hl			;7c78
	push bc			;7c79
	ld bc,02000h		;7c7a   ; la tabla de colores
	add hl,bc			;7c7d
	ld de,00120h		;7c7e   ; los 36 caracteres
	pop bc			;7c81
	ld a,c			;7c82
	ld (0eacbh),a		;7c83   ; guarda el color que pasa
	call rellena_vram		;7c86   ; DE bytes de valor C desde HL
	pop hl			;7c89
	ld bc,00800h		;7c8a
	add hl,bc			;7c8d
	ld a,(0eacbh)		;7c8e   ; el color que pasa
	ld c,a			;7c91
	jp mole_color_tercio		;7c92   ; y otra vuelta
mole_color_siguiente:
	inc c			;7c95
	jp mole_color		;7c96   ; y otra vuelta
borra_la_mole:
	ld a,004h		;7c99   ; las filas 4 a 19
borra_mole_fila:
	cp 014h		;7c9b
	ret nc			;7c9d   ; ya esta
	ld l,a			;7c9e
	ld h,000h		;7c9f
	ld bc,07b82h		;7ca1   ; el fondo de cada fila
	add hl,bc			;7ca4
	ld c,(hl)			;7ca5
	push bc			;7ca6
	ld l,a			;7ca7
	ld h,000h		;7ca8
	add hl,hl			;7caa   ; por 32
	add hl,hl			;7cab
	add hl,hl			;7cac
	add hl,hl			;7cad
	add hl,hl			;7cae
	ld bc,01814h		;7caf   ; desde la columna 20
	add hl,bc			;7cb2
	ld de,0000ch		;7cb3   ; doce caracteres
	pop bc			;7cb6
	push af			;7cb7
	call rellena_vram		;7cb8   ; DE bytes de valor C desde HL
	pop af			;7cbb
	inc a			;7cbc
	jp borra_mole_fila		;7cbd   ; y otra vuelta
pinta_mole:		; Los caracteres de la mole, y ella: 12 x 16
	ld hl,00340h		;7cc0   ; el caracter 0x68
mole_tercio:
	ld a,h			;7cc3   ; los tres tercios
	cp 018h		;7cc4
	jp nc,mole_bloques		;7cc6
	ld e,l			;7cc9
	ld d,h			;7cca
	push hl			;7ccb
	ld bc,00120h		;7ccc   ; 36 caracteres
	ld hl,0b694h		;7ccf   ; sus dibujos
	call copia_a_vram		;7cd2   ; BC bytes de HL (memoria) a DE (VRAM)
	pop hl			;7cd5
	push hl			;7cd6
	ld bc,02000h		;7cd7
	add hl,bc			;7cda
	ex de,hl			;7cdb
	ld bc,00120h		;7cdc
	ld hl,0b7b4h		;7cdf   ; y sus colores
	call copia_a_vram		;7ce2   ; BC bytes de HL (memoria) a DE (VRAM)
	pop hl			;7ce5
	ld bc,00800h		;7ce6
	add hl,bc			;7ce9
	jp mole_tercio		;7cea   ; y otra vuelta
mole_bloques:
	ld a,010h		;7ced   ; de abajo arriba
	ld (0eacch),a		;7cef   ; la fila de la mole: 0x10
mole_bloque:
	cp 004h		;7cf2   ; cuatro bloques iguales de cuatro filas
	ret c			;7cf4   ; ya estan los cuatro
	ld l,000h		;7cf5
	push af			;7cf7
	ld a,068h		;7cf8   ; el caracter 0x68
	ld (0eacdh),a		;7cfa   ; el caracter de la mole: 0x68
mole_fila:
	ld a,l			;7cfd
	cp 004h		;7cfe
	jp nc,mole_bloque_siguiente		;7d00
	xor a			;7d03
	push hl			;7d04
	push af			;7d05
	ld a,(0eacch)		;7d06   ; la fila de la mole
	add a,l			;7d09
	ld l,a			;7d0a
	ld h,000h		;7d0b
	add hl,hl			;7d0d   ; por 32
	add hl,hl			;7d0e
	add hl,hl			;7d0f
	add hl,hl			;7d10
	add hl,hl			;7d11
	ld bc,01814h		;7d12   ; la columna 20 de esa fila
	add hl,bc			;7d15
	ld (0eaceh),hl		;7d16   ; guarda la casilla de la mole
	pop af			;7d19
mole_columna:
	cp 006h		;7d1a   ; seis columnas, y las mismas al lado
	jp nc,mole_fila_siguiente		;7d1c
	push af			;7d1f
	ld a,(0eacdh)		;7d20   ; el caracter de la mole
	ld e,a			;7d23
	ld hl,(0eaceh)		;7d24   ; la casilla de la mole
	push hl			;7d27
	push af			;7d28
	call escribe_vram		;7d29   ; E, en la direccion HL de la VRAM
	pop af			;7d2c
	inc a			;7d2d
	ld (0eacdh),a		;7d2e   ; guarda el caracter de la mole
	dec a			;7d31
	ld e,a			;7d32
	pop hl			;7d33
	inc hl			;7d34
	ld (0eaceh),hl		;7d35   ; guarda la casilla de la mole
	ld bc,00005h		;7d38   ; seis columnas mas alla
	add hl,bc			;7d3b
	call escribe_vram		;7d3c   ; E, en la direccion HL de la VRAM
	pop af			;7d3f
	inc a			;7d40
	jp mole_columna		;7d41   ; y otra vuelta
mole_fila_siguiente:
	pop hl			;7d44
	inc l			;7d45
	jp mole_fila		;7d46   ; y otra vuelta
mole_bloque_siguiente:
	pop af			;7d49
	sub 004h		;7d4a
	ld (0eacch),a		;7d4c   ; guarda la fila de la mole
	jp mole_bloque		;7d4f   ; y otra vuelta
pinta_pasillo:
	xor a			;7d52
pasillo_fila:
	cp 016h		;7d53   ; 22 filas
	jp nc,juntas		;7d55
	ld l,a			;7d58
	ld h,000h		;7d59
	ld bc,07b82h		;7d5b   ; el caracter de esa fila
	add hl,bc			;7d5e
	ld c,(hl)			;7d5f
	push bc			;7d60
	ld l,a			;7d61
	ld h,000h		;7d62
	add hl,hl			;7d64   ; por 32
	add hl,hl			;7d65
	add hl,hl			;7d66
	add hl,hl			;7d67
	add hl,hl			;7d68
	ld bc,01800h		;7d69   ; el mapa
	add hl,bc			;7d6c
	ld de,00020h		;7d6d   ; de lado a lado
	pop bc			;7d70
	push af			;7d71
	call rellena_vram		;7d72   ; DE bytes de valor C desde HL
	pop af			;7d75
	inc a			;7d76
	jp pasillo_fila		;7d77   ; y otra vuelta
juntas:
	ld l,000h		;7d7a
junta:
	ld a,l			;7d7c   ; 32 columnas
	cp 020h		;7d7d
	ret nc			;7d7f   ; ya estan las 32
	ld a,l			;7d80
	and 003h		;7d81   ; una junta cada cuatro
	push hl			;7d83
	or a			;7d84
	jp nz,junta_siguiente		;7d85   ; aqui no hay junta
	ld h,018h		;7d88   ; fila 0
	ld e,00bh		;7d8a
	push hl			;7d8c
	call escribe_vram		;7d8d   ; E, en la direccion HL de la VRAM
	pop bc			;7d90
	ld b,000h		;7d91
	ld hl,01820h		;7d93   ; fila 1
	add hl,bc			;7d96
	ld e,007h		;7d97
	push bc			;7d99
	call escribe_vram		;7d9a   ; E, en la direccion HL de la VRAM
	pop bc			;7d9d
	ld b,000h		;7d9e
	ld hl,01840h		;7da0   ; fila 2
	add hl,bc			;7da3
	ld e,00bh		;7da4
	push bc			;7da6
	call escribe_vram		;7da7   ; E, en la direccion HL de la VRAM
	pop bc			;7daa
	ld b,000h		;7dab
	ld hl,01860h		;7dad   ; fila 3
	add hl,bc			;7db0
	ld e,007h		;7db1
	push bc			;7db3
	call escribe_vram		;7db4   ; E, en la direccion HL de la VRAM
	pop bc			;7db7
	ld b,000h		;7db8
	ld hl,01a80h		;7dba   ; fila 20
	add hl,bc			;7dbd
	ld e,007h		;7dbe
	push bc			;7dc0
	call escribe_vram		;7dc1   ; E, en la direccion HL de la VRAM
	pop bc			;7dc4
	ld b,000h		;7dc5
	ld hl,01aa0h		;7dc7   ; y fila 21
	add hl,bc			;7dca
	ld e,00bh		;7dcb
	call escribe_vram		;7dcd   ; E, en la direccion HL de la VRAM
junta_siguiente:
	pop hl			;7dd0
	inc l			;7dd1
	jp junta		;7dd2   ; y otra vuelta
corre_juntas:		; Corre las vigas del techo y del suelo: a la izquierda si A es positivo, a la derecha si no
	ld hl,0ffdeh		;7dd5   ; 34 bytes en la pila
	add hl,sp			;7dd8   ; en la pila
	ld sp,hl			;7dd9
	ld l,a			;7dda
	ld a,l			;7ddb
	ld (0ead0h),a		;7ddc   ; guarda lo que se corre el fondo
	ld a,(0e933h)		;7ddf   ; lo corrido del fondo, para las juntas
	add a,l			;7de2   ; donde caen las juntas
	ld (0e933h),a		;7de3   ; guarda lo corrido del fondo, para las juntas
	xor a			;7de6
	ld hl,01800h		;7de7
juntas_fila:
	cp 016h		;7dea   ; 22 filas
	jp nc,juntas_corridos		;7dec   ; ya estan
	push hl			;7def
	push af			;7df0
	cp 004h		;7df1   ; las cuatro de arriba...
	jp c,lee_fila_de_juntas		;7df3
	cp 014h		;7df6   ; ...y las dos de abajo
	jp c,juntas_fila_siguiente		;7df8   ; las del medio son lisas
lee_fila_de_juntas:
	push hl			;7dfb
	push af			;7dfc
	push hl			;7dfd
	ld hl,0000bh		;7dfe
	add hl,sp			;7e01   ; en la pila
	ex de,hl			;7e02
	ld bc,00020h		;7e03   ; una fila
	pop hl			;7e06
	call copia_de_vram		;7e07   ; la fila entera, de la pantalla
	pop hl			;7e0a
	ld l,h			;7e0b
	ld h,000h		;7e0c
	ld bc,07b82h		;7e0e   ; lo que lleva esa fila
	add hl,bc			;7e11
	ld a,(0e933h)		;7e12   ; lo corrido del fondo, para las juntas
	and 007h		;7e15   ; uno de cada ocho lleva junta
	jp nz,sin_junta		;7e17   ; no toca
	ld a,001h		;7e1a   ; uno mas: el dibujo de la junta
	jp caracter_nuevo		;7e1c
sin_junta:
	xor a			;7e1f
caracter_nuevo:
	add a,(hl)			;7e20   ; la junta es el caracter siguiente
	ld hl,00027h		;7e21   ; entra por los dos lados
	add hl,sp			;7e24   ; en la pila
	ld (hl),a			;7e25
	ld hl,00006h		;7e26
	add hl,sp			;7e29   ; en la pila
	ld (hl),a			;7e2a
	ld a,(0e8f5h)		;7e2b   ; la x de la ventana sobre el pasillo
	cp 00ch		;7e2e   ; en el borde izquierdo no se ve nada mas
	jp nc,mira_fin_del_pasillo		;7e30
	ld hl,00006h		;7e33
	add hl,sp			;7e36   ; en la pila
	ld (hl),000h		;7e37   ; en blanco
	jp escribe_fila_de_juntas		;7e39
mira_fin_del_pasillo:
	ld a,(0e8f5h)		;7e3c   ; la x de la ventana sobre el pasillo
	cp 0b5h		;7e3f   ; ni en el derecho
	jp c,escribe_fila_de_juntas		;7e41
	ld hl,00027h		;7e44
	add hl,sp			;7e47   ; en la pila
	ld (hl),000h		;7e48   ; en blanco
escribe_fila_de_juntas:
	pop de			;7e4a
	ld a,(0ead0h)		;7e4b   ; lo que se corre el fondo
	and 080h		;7e4e   ; a que lado
	jp z,corre_juntas_a_la_izquierda		;7e50   ; a la izquierda
	ld hl,00004h		;7e53   ; un caracter a la derecha...
	add hl,sp			;7e56   ; en la pila
	jp fila_corrida		;7e57
corre_juntas_a_la_izquierda:
	ld hl,00006h		;7e5a   ; ...o a la izquierda
	add hl,sp			;7e5d   ; en la pila
fila_corrida:
	ld bc,00020h		;7e5e
	call copia_a_vram		;7e61   ; BC bytes de HL (memoria) a DE (VRAM)
juntas_fila_siguiente:
	pop af			;7e64
	inc a			;7e65
	pop de			;7e66
	ld hl,00020h		;7e67
	add hl,de			;7e6a
	jp juntas_fila		;7e6b   ; y otra vuelta
juntas_corridos:
	ld hl,00022h		;7e6e   ; devuelve la pila
	add hl,sp			;7e71   ; en la pila
	ld sp,hl			;7e72
	ret			;7e73

; ----------------------------------------------------------------------
; DATOS robot_que_gira: Los cuatro dibujos del salto
;   0x7e74..0x7e7c  (8 bytes)
DATA_robot_que_gira:
	defw 0927bh,092fbh,0937bh,093fbh	; 7e74  -> DATA_robot_girando 0x92fb 0x937b 0x93fb

; ======================================================================
; CODIGO 0x7e7c..0x8390  (1300 bytes)
; ======================================================================


carga_dibujos_de_la_pelea:
	xor a			;7e7c
	ld (0e933h),a		;7e7d   ; lo corrido del fondo, para las juntas: a cero
	ld e,00ch		;7e80   ; el sprite 12: el chispazo grande
	ld hl,0a778h		;7e82   ; la explosion y el chispazo, grandes
	push de			;7e85
	call carga_sprite		;7e86   ; los 32 bytes de HL al sprite E
	pop de			;7e89
	inc e			;7e8a
	ld hl,0a798h		;7e8b   ; el 13: el chispazo pequeno
	push de			;7e8e
	call carga_sprite		;7e8f   ; los 32 bytes de HL al sprite E
	pop de			;7e92
	inc e			;7e93
	ld hl,0a7f8h		;7e94   ; el 14: la bola de la mole
	call carga_sprite		;7e97   ; los 32 bytes de HL al sprite E
	ld l,000h		;7e9a
robot_que_gira_sprites:
	ld a,l			;7e9c   ; cuatro dibujos de 32 x 32
	cp 004h		;7e9d
	jp nc,caracteres_de_la_pelea		;7e9f
	ld a,l			;7ea2
	add a,a			;7ea3   ; por 16
	add a,a			;7ea4
	add a,a			;7ea5
	add a,a			;7ea6
	add a,03ch		;7ea7   ; dieciseis caracteres (cuatro sprites) cada uno
	ld e,a			;7ea9
	push hl			;7eaa
	ld h,000h		;7eab
	add hl,hl			;7ead   ; dos bytes por direccion
	ld bc,07e74h		;7eae   ; los cuatro dibujos del salto
	add hl,bc			;7eb1
	ld a,(hl)			;7eb2
	inc hl			;7eb3
	ld h,(hl)			;7eb4
	ld l,a			;7eb5
	ld c,040h		;7eb6   ; y los espejos, 64 caracteres mas alla
	call carga_robot_que_gira		;7eb8   ; cuatro sprites de HL en el E y, C sprites mas alla, los mismos en espejo
	pop hl			;7ebb
	inc l			;7ebc
	jp robot_que_gira_sprites		;7ebd   ; y otra vuelta
caracteres_de_la_pelea:
	xor a			;7ec0
	ld hl,00020h		;7ec1
vigas_y_suelo:
	cp 003h		;7ec4   ; los tres tercios
	ret nc			;7ec6   ; ya esta
	push hl			;7ec7
	push af			;7ec8
	ld e,l			;7ec9
	ld d,h			;7eca
	push hl			;7ecb
	ld bc,00070h		;7ecc   ; catorce caracteres, desde el 4
	ld hl,0a3b8h		;7ecf   ; catorce caracteres, del 4 al 17: vigas, juntas y suelo
	call copia_a_vram		;7ed2   ; BC bytes de HL (memoria) a DE (VRAM)
	pop hl			;7ed5
	push hl			;7ed6
	ld bc,02000h		;7ed7   ; la tabla de colores
	add hl,bc			;7eda
	ex de,hl			;7edb
	ld bc,00040h		;7edc   ; ocho con sus colores
	ld hl,0a428h		;7edf   ; los de los ocho primeros
	call copia_a_vram		;7ee2   ; BC bytes de HL (memoria) a DE (VRAM)
	pop hl			;7ee5
	ld bc,02040h		;7ee6   ; los colores de los seis
	add hl,bc			;7ee9   ; y los otros seis
	ld de,00030h		;7eea   ; 48 bytes
	ld c,041h		;7eed   ; azul sobre negro
	call rellena_vram		;7eef   ; DE bytes de valor C desde HL
	pop af			;7ef2
	inc a			;7ef3
	pop hl			;7ef4
	ld bc,00800h		;7ef5
	add hl,bc			;7ef8
	jp vigas_y_suelo		;7ef9   ; y otra vuelta

; ----------------------------------------------------------------------
; ===== DIBUJOS DE SEIS POR SEIS =====
; Cada dibujo son 36 marcas, una por caracter: 0, vacio; 255, con un color por fila; otra cosa, ese color entero. Detras, ocho bytes por cada caracter que no este vacio, y luego los ocho colores de cada 255.
; ----------------------------------------------------------------------
borra_jugador:
	ld a,(0e8eeh)		;7efc   ; si el jugador mira a la derecha
	dec a			;7eff   ; a la derecha se dibuja tal cual
	jp z,mira_que_borrar		;7f00
	ld a,(0e8e9h)		;7f03   ; si el jugador va dando vueltas en el aire (sprites)
	dec a			;7f06   ; y girando en el aire son sprites
	jp z,mira_que_borrar		;7f07
	ld hl,0e8eeh		;7f0a   ; si el jugador mira a la derecha
	ld a,(0e8efh)		;7f0d   ; hacia donde mira el jugador pintado
	cp (hl)			;7f10   ; miraba a otro lado: hay que darle la vuelta
	jp nz,da_la_vuelta_al_jugador		;7f11   ; se ha dado la vuelta
	ld hl,(0e907h)		;7f14   ; el dibujo del jugador
	ex de,hl			;7f17
	ld hl,(0e909h)		;7f18   ; el dibujo del jugador que esta pintado
	ld a,e			;7f1b   ; o ha cambiado de dibujo
	cp l			;7f1c
	jp nz,mismo_dibujo		;7f1d   ; es otro dibujo
	ld a,d			;7f20
	cp h			;7f21
mismo_dibujo:
	jp z,mira_que_borrar		;7f22   ; es el mismo: el espejo ya esta hecho
da_la_vuelta_al_jugador:
	ld de,0e934h		;7f25   ; el dibujo en espejo del jugador
	ld hl,(0e907h)		;7f28   ; el dibujo del jugador
	call espejo_de_dibujo		;7f2b   ; el nuevo, en espejo
mira_que_borrar:
	ld bc,0a778h		;7f2e   ; la explosion y el chispazo, grandes
	ld hl,(0e909h)		;7f31   ; el dibujo del jugador que esta pintado
	ld a,l			;7f34
	cp c			;7f35
	jp nz,borra_si_hay		;7f36
	ld a,h			;7f39
	cp b			;7f3a
borra_si_hay:
	ret z			;7f3b   ; no habia nada pintado
	ld a,(0eac4h)		;7f3c   ; si lo pintado son sprites
	dec a			;7f3f   ; lo pintado son caracteres
	jp nz,borra_caracteres		;7f40
	xor a			;7f43
	ld hl,01b00h		;7f44   ; eran cuatro sprites
borra_sprites_del_jugador:
	cp 004h		;7f47
	ret nc			;7f49
	ld e,0bfh		;7f4a   ; por debajo de la pantalla
	push hl			;7f4c
	push af			;7f4d
	call escribe_en_las_dos		;7f4e   ; E en el sitio HL de las dos tablas de sprites
	pop af			;7f51
	inc a			;7f52
	pop hl			;7f53
	inc hl			;7f54
	inc hl			;7f55
	inc hl			;7f56
	inc hl			;7f57
	jp borra_sprites_del_jugador		;7f58   ; y otra vuelta
borra_caracteres:
	ld a,(0e8efh)		;7f5b   ; hacia donde mira el jugador pintado
	ld c,a			;7f5e
	push bc			;7f5f
	ld a,(0e39dh)		;7f60   ; la y donde esta pintado el jugador
	ld c,a			;7f63
	ld a,(0e39ch)		;7f64   ; la x donde esta pintado el jugador
	ld e,a			;7f67
	ld hl,(0e909h)		;7f68   ; el dibujo del jugador que esta pintado
	call borra_dibujo		;7f6b   ; quita de la pantalla un dibujo HL en E, C: pone en cada casilla el fondo de su fila
	pop bc			;7f6e
	ret			;7f6f
borra_dibujo:		; Quita de la pantalla un dibujo HL en E, C: pone en cada casilla el fondo de su fila
	ld a,c			;7f70
	ld (0ead3h),a		;7f71   ; guarda la y del dibujo
	ld (0ead1h),hl		;7f74   ; guarda las marcas del dibujo que se borra
	ld l,e			;7f77
	ld h,000h		;7f78
	ld b,001h		;7f7a   ; la x va de cuatro en cuatro puntos: entre dos, su columna
	push bc			;7f7c
	call divide_por_dos		;7f7d   ; HL partido por dos B veces
	ex de,hl			;7f80
	pop hl			;7f81
	ld h,000h		;7f82
	add hl,hl			;7f84   ; por cuatro: la y por 32 y entre ocho
	add hl,hl			;7f85
	add hl,de			;7f86
	ld bc,01800h		;7f87   ; el mapa
	add hl,bc			;7f8a
	ex de,hl			;7f8b
	ex de,hl			;7f8c
	ld (0ead5h),hl		;7f8d   ; guarda la casilla
	ex de,hl			;7f90
	ld hl,00002h		;7f91
	add hl,sp			;7f94   ; en la pila
	ld a,(hl)			;7f95   ; hacia que lado mira
	or a			;7f96
	jp z,borra_al_reves		;7f97   ; mira a la izquierda
	ld hl,0001ah		;7f9a   ; de izquierda a derecha
	ld (0ead7h),hl		;7f9d   ; guarda el salto a la fila siguiente
	ld bc,00001h		;7fa0   ; hacia la derecha
	jp borra_filas		;7fa3
borra_al_reves:
	ld hl,00005h		;7fa6   ; en espejo se recorre de derecha a izquierda
	add hl,de			;7fa9
	ex de,hl			;7faa
	ex de,hl			;7fab
	ld (0ead5h),hl		;7fac   ; guarda la casilla
	ex de,hl			;7faf
	ld hl,00026h		;7fb0
	ld (0ead7h),hl		;7fb3   ; guarda el salto a la fila siguiente
	ld bc,0ffffh		;7fb6   ; hacia la izquierda
borra_filas:
	xor a			;7fb9
	ld (0ead4h),a		;7fba   ; la fila del dibujo: a cero
borra_fila:
	cp 006h		;7fbd   ; seis filas
	jp nc,colores_de_las_vigas		;7fbf
	push af			;7fc2
	xor a			;7fc3
borra_columna:
	cp 006h		;7fc4   ; seis columnas
	jp nc,borra_fila_siguiente		;7fc6
	push af			;7fc9
	ld hl,(0ead1h)		;7fca   ; las marcas del dibujo que se borra
	ld a,(hl)			;7fcd
	inc hl			;7fce
	ld (0ead1h),hl		;7fcf   ; guarda las marcas del dibujo que se borra
	ld l,c			;7fd2
	ld h,b			;7fd3
	ld (0ead9h),hl		;7fd4   ; guarda hacia donde se recorre la fila
	or a			;7fd7
	jp z,borra_columna_siguiente		;7fd8   ; vacio
	ld a,e			;7fdb
	sub 0c0h		;7fdc   ; por debajo del pasillo
	ld a,d			;7fde
	sbc a,01ah		;7fdf
	jp nc,borra_columna_siguiente		;7fe1
	push de			;7fe4
	ld a,(0ead3h)		;7fe5   ; la y del dibujo
	rrca			;7fe8   ; entre 8
	rrca			;7fe9
	rrca			;7fea
	and 01fh		;7feb
	ld hl,(0ead4h)		;7fed   ; la fila del dibujo
	add a,l			;7ff0
	ld l,a			;7ff1
	ld h,000h		;7ff2
	ld bc,07b82h		;7ff4   ; el caracter del fondo de esa fila
	add hl,bc			;7ff7
	ld e,(hl)			;7ff8
	pop hl			;7ff9
	call escribe_vram		;7ffa   ; E, en la direccion HL de la VRAM
borra_columna_siguiente:
	pop af			;7ffd
	inc a			;7ffe
	ld hl,(0ead5h)		;7fff   ; la casilla
	push hl			;8002
	ld hl,(0ead9h)		;8003   ; hacia donde se recorre la fila
	ld c,l			;8006
	ld b,h			;8007
	pop hl			;8008
	add hl,bc			;8009
	ex de,hl			;800a
	ex de,hl			;800b
	ld (0ead5h),hl		;800c   ; guarda la casilla
	ex de,hl			;800f
	jp borra_columna		;8010   ; y otra vuelta
borra_fila_siguiente:
	pop af			;8013
	inc a			;8014
	ld (0ead4h),a		;8015   ; guarda la fila del dibujo
	ex de,hl			;8018
	ex de,hl			;8019
	ld hl,(0ead7h)		;801a   ; el salto a la fila siguiente
	ex de,hl			;801d
	add hl,de			;801e
	ex de,hl			;801f
	ex de,hl			;8020
	ld (0ead5h),hl		;8021   ; guarda la casilla
	ex de,hl			;8024
	jp borra_fila		;8025   ; y otra vuelta
colores_de_las_vigas:		; Ya que esta, cambia los colores de dos caracteres: las vigas parpadean al moverse el jugador
	xor a			;8028   ; dos caracteres
	ld hl,02050h		;8029   ; los colores del caracter 10
viga:
	cp 002h		;802c
	ret nc			;802e   ; ya estan
	push af			;802f
	xor a			;8030
viga_fila:
	cp 008h		;8031   ; ocho filas
	jp nc,viga_siguiente		;8033
	push af			;8036
	push hl			;8037
	call lee_vram		;8038   ; el byte HL de la VRAM, en A
	xor 0f0h		;803b   ; cambia el color de la letra por su contrario
	ld e,a			;803d
	pop hl			;803e
	ld (0ead5h),hl		;803f   ; guarda la casilla
	call escribe_vram		;8042   ; E, en la direccion HL de la VRAM
	pop af			;8045
	inc a			;8046
	ld hl,(0ead5h)		;8047   ; la casilla
	inc hl			;804a
	jp viga_fila		;804b   ; y otra vuelta
viga_siguiente:
	pop af			;804e
	inc a			;804f
	ld bc,00ff8h		;8050   ; el mismo, un tercio mas alla y al reves
	add hl,bc			;8053
	jp viga		;8054   ; y otra vuelta
pinta_jugador_pelea:
	ld hl,(0e907h)		;8057   ; lo que se pinta ahora sera lo que se borre luego
	ld (0e909h),hl		;805a   ; guarda el dibujo del jugador que esta pintado
	ld a,l			;805d
	ld (0eadbh),a		;805e   ; guarda el dibujo del sprite
	ld a,(0e8eeh)		;8061   ; si el jugador mira a la derecha
	ld (0e8efh),a		;8064   ; guarda hacia donde mira el jugador pintado
	or a			;8067
	jp nz,pon_al_jugador		;8068   ; mira a la derecha
	ld a,l			;806b
	add a,040h		;806c   ; en espejo, los sprites estan 64 mas alla
	ld (0eadbh),a		;806e   ; guarda el dibujo del sprite
pon_al_jugador:
	ld a,(0e39bh)		;8071   ; la y del jugador
	ld (0e39dh),a		;8074   ; guarda la y donde esta pintado el jugador
	ld (0eaddh),a		;8077   ; guarda la y del sprite
	ld hl,0e8f5h		;807a   ; la x de la ventana sobre el pasillo
	ld a,(0e39ah)		;807d   ; donde esta en la ventana
	sub (hl)			;8080
	ld (0e39ch),a		;8081   ; guarda la x donde esta pintado el jugador
	add a,a			;8084   ; por cuatro
	add a,a			;8085
	ld (0eadch),a		;8086   ; guarda la x del sprite
	ld hl,01b00h		;8089
	ld (0eadfh),hl		;808c   ; guarda el sitio en la tabla de sprites
	ld a,(0e8e9h)		;808f   ; si el jugador va dando vueltas en el aire (sprites)
	or a			;8092   ; no va por el aire: caracteres
	jp z,jugador_de_caracteres		;8093   ; pisando el suelo
	ld a,001h		;8096   ; lo pintado seran sprites
	ld (0eac4h),a		;8098   ; si lo pintado son sprites: 1
	ld l,000h		;809b
	ld a,(0eaddh)		;809d   ; la y del sprite
	add a,008h		;80a0   ; ocho mas abajo
	ld (0eaddh),a		;80a2   ; guarda la y del sprite
girando_fila:
	ld a,l			;80a5   ; dos filas
	cp 002h		;80a6
	ret nc			;80a8   ; ya estan
	push hl			;80a9
	ld l,000h		;80aa
	ld a,(0eadch)		;80ac   ; la x del sprite
	add a,010h		;80af
girando_columna:
	ld e,a			;80b1
	ld a,l			;80b2
	cp 002h		;80b3   ; dos columnas
	jp nc,girando_fila_siguiente		;80b5
	ld a,e			;80b8
	ld (0eadeh),a		;80b9   ; guarda la x de este sprite
	push de			;80bc
	push hl			;80bd
	ld a,(0eaddh)		;80be   ; la y del sprite
	ld e,a			;80c1
	ld hl,(0eadfh)		;80c2   ; el sitio en la tabla de sprites
	inc hl			;80c5
	push hl			;80c6
	dec hl			;80c7
	call escribe_en_las_dos		;80c8   ; E en el sitio HL de las dos tablas de sprites
	ld hl,0eadeh		;80cb   ; la x de este sprite
	ld e,(hl)			;80ce
	pop hl			;80cf
	inc hl			;80d0
	push hl			;80d1
	dec hl			;80d2
	call escribe_en_las_dos		;80d3   ; E en el sitio HL de las dos tablas de sprites
	ld a,(0eadbh)		;80d6   ; el dibujo del sprite
	ld e,a			;80d9
	pop hl			;80da
	inc hl			;80db
	ld (0eadfh),hl		;80dc   ; guarda el sitio en la tabla de sprites
	dec hl			;80df
	push af			;80e0
	call escribe_en_las_dos		;80e1   ; E en el sitio HL de las dos tablas de sprites
	ld hl,(0eadfh)		;80e4   ; el sitio en la tabla de sprites
	inc hl			;80e7
	ld (0eadfh),hl		;80e8   ; guarda el sitio en la tabla de sprites
	dec hl			;80eb
	ld e,007h		;80ec   ; azul claro
	call escribe_en_las_dos		;80ee   ; E en el sitio HL de las dos tablas de sprites
	pop af			;80f1
	add a,004h		;80f2   ; el sprite siguiente
	ld (0eadbh),a		;80f4   ; guarda el dibujo del sprite
	pop hl			;80f7
	inc l			;80f8
	dec sp			;80f9
	pop af			;80fa
	inc sp			;80fb
	add a,010h		;80fc
	jp girando_columna		;80fe   ; y otra vuelta
girando_fila_siguiente:
	pop hl			;8101
	inc l			;8102
	ld a,(0eaddh)		;8103   ; la y del sprite
	add a,010h		;8106
	ld (0eaddh),a		;8108   ; guarda la y del sprite
	jp girando_fila		;810b   ; y otra vuelta
jugador_de_caracteres:
	call pinta_jugador_de_caracteres		;810e
	ret			;8111
escribe_en_las_dos:		; E en el sitio HL de las dos tablas de sprites
	push de			;8112
	ld (0eae1h),hl		;8113   ; guarda el sitio en la tabla de sprites
	call escribe_vram		;8116   ; E, en la direccion HL de la VRAM
	pop de			;8119
	ld hl,(0eae1h)		;811a   ; el sitio en la tabla de sprites
	ld bc,00080h		;811d   ; la segunda, 128 bytes despues
	add hl,bc			;8120
	call escribe_vram		;8121   ; E, en la direccion HL de la VRAM
	ret			;8124
pinta_jugador_de_caracteres:
	xor a			;8125
	ld (0eac4h),a		;8126   ; si lo pintado son sprites: a cero
	ld hl,0e39ch		;8129   ; la x donde esta pintado el jugador
	ld l,(hl)			;812c
	ld h,000h		;812d
	ld b,001h		;812f   ; la x entre dos
	call divide_por_dos		;8131   ; HL partido por dos B veces
	ex de,hl			;8134
	ld hl,0e39dh		;8135   ; la y donde esta pintado el jugador
	ld l,(hl)			;8138
	ld h,000h		;8139   ; la y por cuatro
	add hl,hl			;813b   ; por 4
	add hl,hl			;813c
	add hl,de			;813d
	ld bc,01800h		;813e   ; el mapa
	add hl,bc			;8141
	ld a,(0e8eeh)		;8142   ; si el jugador mira a la derecha
	ld c,a			;8145
	push bc			;8146
	ld c,l			;8147
	ld b,h			;8148
	ld e,044h		;8149   ; los caracteres 0x44 a 0x67
	ld a,(0e8eeh)		;814b   ; si el jugador mira a la derecha
	or a			;814e   ; mira si es cero
	jp z,usa_el_espejo		;814f   ; mirando a la izquierda...
	ld hl,(0e907h)		;8152   ; el dibujo del jugador
	jp pinta_sus_36		;8155
usa_el_espejo:
	ld hl,0e934h		;8158   ; ...el que esta en espejo
pinta_sus_36:
	call pinta_dibujo		;815b   ; un dibujo HL de 6 x 6 en la casilla BC, con los caracteres desde el E
	pop bc			;815e
	ret			;815f
pinta_dibujo:		; Un dibujo HL de 6 x 6 en la casilla BC, con los caracteres desde el E
	ld (0eae3h),hl		;8160   ; guarda el dibujo que se pinta
	ld l,c			;8163
	ld h,b			;8164
	ld (0eae6h),hl		;8165   ; guarda la casilla
	ld hl,0eaedh		;8168   ; el primer caracter
	ld (hl),e			;816b
	ld hl,00002h		;816c
	add hl,sp			;816f   ; en la pila
	push de			;8170
	ld a,(hl)			;8171
	or a			;8172   ; hacia que lado
	jp nz,dibujo_del_derecho		;8173   ; tal cual
	ld a,e			;8176   ; en espejo, la fila va de 5 a 0
	add a,005h		;8177
	ld e,a			;8179
	ld a,00ch		;817a   ; al bajar de fila, doce adelante
	ld (0eaebh),a		;817c   ; lo que cambia el caracter al bajar de fila: 0x0C
	ld a,0ffh		;817f   ; y uno atras en cada columna
	ld (0eaech),a		;8181   ; lo que cambia el caracter en cada columna: 0xFF
	jp dibujo_filas		;8184
dibujo_del_derecho:
	xor a			;8187
	ld (0eaebh),a		;8188   ; lo que cambia el caracter al bajar de fila: a cero
	ld a,001h		;818b   ; uno adelante en cada columna
	ld (0eaech),a		;818d   ; lo que cambia el caracter en cada columna: 1
dibujo_filas:
	xor a			;8190
	ld (0eaeah),a		;8191   ; la fila: a cero
	ld hl,(0eae3h)		;8194   ; el dibujo que se pinta
	ld (0eae8h),hl		;8197   ; guarda las marcas del dibujo
dibujo_fila:
	ld a,(0eaeah)		;819a   ; la fila
	cp 006h		;819d   ; seis filas
	jp nc,dibujo_a_la_vram		;819f
	push af			;81a2
	xor a			;81a3
dibujo_columna:
	cp 006h		;81a4   ; seis columnas
	jp nc,dibujo_fila_siguiente		;81a6
	push af			;81a9
	ld a,e			;81aa
	ld hl,0eae5h		;81ab   ; el caracter
	ld (hl),e			;81ae
	ld hl,(0eaedh)		;81af   ; el primer caracter
	sub l			;81b2
	ld l,a			;81b3
	ld h,000h		;81b4
	ex de,hl			;81b6
	ld hl,(0eae8h)		;81b7   ; las marcas del dibujo
	ex de,hl			;81ba
	add hl,de			;81bb
	ld a,(hl)			;81bc
	or a			;81bd
	jp z,dibujo_columna_siguiente		;81be   ; vacio: no toca lo que haya
	ld hl,(0eae6h)		;81c1   ; la casilla
	ld a,l			;81c4
	sub 0c0h		;81c5   ; por debajo del pasillo
	ld a,h			;81c7
	sbc a,01ah		;81c8
	jp nc,dibujo_columna_siguiente		;81ca   ; no se pinta
	ld a,(0eae5h)		;81cd   ; el caracter
	ld e,a			;81d0
	call escribe_vram		;81d1   ; su caracter en el mapa
dibujo_columna_siguiente:
	pop af			;81d4
	inc a			;81d5
	push af			;81d6
	ld hl,(0eae6h)		;81d7   ; la casilla
	inc hl			;81da
	ld (0eae6h),hl		;81db   ; guarda la casilla
	ld a,(0eae5h)		;81de   ; el caracter
	ld hl,(0eaech)		;81e1   ; lo que cambia el caracter en cada columna
	add a,l			;81e4
	ld e,a			;81e5
	pop af			;81e6
	jp dibujo_columna		;81e7   ; y otra vuelta
dibujo_fila_siguiente:
	pop af			;81ea
	inc a			;81eb
	ld (0eaeah),a		;81ec   ; guarda la fila
	ld hl,(0eae6h)		;81ef   ; la casilla
	ld bc,0001ah		;81f2
	add hl,bc			;81f5
	ld (0eae6h),hl		;81f6   ; guarda la casilla
	ld a,e			;81f9
	ld hl,(0eaebh)		;81fa   ; lo que cambia el caracter al bajar de fila
	add a,l			;81fd
	ld e,a			;81fe
	jp dibujo_fila		;81ff   ; y otra vuelta
dibujo_a_la_vram:		; Y ahora los dibujos y los colores, en los tres tercios
	xor a			;8202
	pop hl			;8203
	ld h,000h		;8204
	add hl,hl			;8206   ; por 8
	add hl,hl			;8207
	add hl,hl			;8208
dibujo_en_tercio:
	cp 003h		;8209   ; tres tercios
	ret nc			;820b   ; ya estan
	push hl			;820c
	ld (0eaeah),a		;820d   ; la fila: a cero
	ld hl,(0eae3h)		;8210   ; el dibujo que se pinta
	ld e,l			;8213
	ld d,h			;8214
	ld (0eae3h),hl		;8215   ; guarda el dibujo que se pinta
	ld hl,00024h		;8218   ; detras de las 36 marcas
	add hl,de			;821b
	ld (0eaeeh),hl		;821c   ; guarda los datos del caracter
	xor a			;821f
	pop hl			;8220
	push hl			;8221
dibujo_caracter:
	cp 024h		;8222   ; los dibujos
	jp nc,dibujo_colores		;8224
	push de			;8227
	push hl			;8228
	push af			;8229
	ld a,(de)			;822a
	or a			;822b
	jp nz,copia_su_dibujo		;822c   ; vacio
	jp dibujo_caracter_siguiente		;822f
copia_su_dibujo:
	ex de,hl			;8232
	ld hl,(0eaeeh)		;8233   ; los datos del caracter
	ld bc,00008h		;8236
	push hl			;8239
	call copia_a_vram		;823a   ; BC bytes de HL (memoria) a DE (VRAM)
	pop hl			;823d
	ld bc,00008h		;823e
	add hl,bc			;8241
	ld (0eaeeh),hl		;8242   ; guarda los datos del caracter
dibujo_caracter_siguiente:
	pop af			;8245
	inc a			;8246
	pop hl			;8247
	ld bc,00008h		;8248
	add hl,bc			;824b
	pop de			;824c
	inc de			;824d
	jp dibujo_caracter		;824e   ; y otra vuelta
dibujo_colores:
	xor a			;8251
	pop hl			;8252
	push hl			;8253
	ex de,hl			;8254
	ld hl,(0eae3h)		;8255   ; el dibujo que se pinta
	ex de,hl			;8258
color_del_caracter:
	cp 024h		;8259   ; los colores
	jp nc,dibujo_otro_tercio		;825b
	push de			;825e
	push hl			;825f
	push af			;8260
	ld a,(de)			;8261
	or a			;8262
	jp nz,mira_su_color		;8263   ; vacio
	jp color_siguiente		;8266
mira_su_color:
	cp 0ffh		;8269   ; 255: ocho colores
	jp nz,un_color		;826b
	ld bc,02000h		;826e
	add hl,bc			;8271
	ex de,hl			;8272
	ld hl,(0eaeeh)		;8273   ; los datos del caracter
	ld bc,00008h		;8276
	push hl			;8279
	call copia_a_vram		;827a   ; BC bytes de HL (memoria) a DE (VRAM)
	pop hl			;827d
	ld bc,00008h		;827e
	add hl,bc			;8281
	ld (0eaeeh),hl		;8282   ; guarda los datos del caracter
	jp color_siguiente		;8285
un_color:
	ld c,a			;8288
	push bc			;8289
	ld bc,02000h		;828a
	add hl,bc			;828d
	ld de,00008h		;828e
	pop bc			;8291
	call rellena_vram		;8292   ; DE bytes de valor C desde HL
color_siguiente:
	pop af			;8295
	inc a			;8296
	pop hl			;8297
	ld bc,00008h		;8298
	add hl,bc			;829b
	pop de			;829c
	inc de			;829d
	jp color_del_caracter		;829e   ; y otra vuelta
dibujo_otro_tercio:
	ld a,(0eaeah)		;82a1   ; la fila
	inc a			;82a4
	pop hl			;82a5
	ld bc,00800h		;82a6
	add hl,bc			;82a9
	jp dibujo_en_tercio		;82aa   ; y otra vuelta
borra_contrario:
	ld bc,0a778h		;82ad   ; la explosion y el chispazo, grandes
	ld hl,(0e90dh)		;82b0   ; el dibujo del contrario que esta pintado
	ld a,l			;82b3   ; no habia nada pintado
	cp c			;82b4
	jp nz,borra_contrario_pintado		;82b5
	ld a,h			;82b8
	cp b			;82b9
borra_contrario_pintado:
	ret z			;82ba   ; nada que borrar
	ld a,(0e8ech)		;82bb   ; si el contrario pintado va sin espejo
	ld c,a			;82be
	push bc			;82bf
	ld a,(0e901h)		;82c0   ; la y donde esta pintado el contrario
	ld c,a			;82c3
	ld a,(0e900h)		;82c4   ; la x donde esta pintado el contrario
	ld e,a			;82c7
	ld hl,(0e90dh)		;82c8   ; el dibujo del contrario que esta pintado
	call borra_dibujo		;82cb   ; quita de la pantalla un dibujo HL en E, C: pone en cada casilla el fondo de su fila
	pop bc			;82ce
	ret			;82cf
pinta_contrario:
	ld hl,(0e90bh)		;82d0   ; el dibujo del contrario
	ld (0e90dh),hl		;82d3   ; guarda el dibujo del contrario que esta pintado
	ld hl,0e8f5h		;82d6   ; la x de la ventana sobre el pasillo
	ld a,(0e8feh)		;82d9   ; la x del contrario
	sub (hl)			;82dc
	ld (0e900h),a		;82dd   ; guarda la x donde esta pintado el contrario
	ld l,a			;82e0
	ld h,000h		;82e1
	ld b,001h		;82e3   ; la x entre dos
	call divide_por_dos		;82e5   ; HL partido por dos B veces
	ex de,hl			;82e8
	ld a,(0e8ffh)		;82e9   ; la y del contrario
	ld (0e901h),a		;82ec   ; guarda la y donde esta pintado el contrario
	ld l,a			;82ef
	ld h,000h		;82f0
	add hl,hl			;82f2   ; la y por cuatro
	add hl,hl			;82f3
	add hl,de			;82f4
	ld bc,01800h		;82f5
	add hl,bc			;82f8
	ex de,hl			;82f9
	ld bc,0eb1fh		;82fa   ; por debajo de esta direccion son del cartucho: sin espejo
	ld hl,(0e90bh)		;82fd   ; el dibujo del contrario
	ld a,l			;8300
	sub c			;8301   ; la resta de 16 bits, para comparar
	ld a,h			;8302
	sbc a,b			;8303
	jp nc,contrario_en_espejo		;8304   ; es de los de memoria
	ld a,001h		;8307   ; sin espejo
	jp pon_contrario_en_pantalla		;8309
contrario_en_espejo:
	xor a			;830c
pon_contrario_en_pantalla:
	ld (0e8ebh),a		;830d   ; si el contrario va sin espejo: a cero
	ld (0e8ech),a		;8310   ; si el contrario pintado va sin espejo: a cero
	ld l,a			;8313
	push hl			;8314
	ld c,e			;8315
	ld b,d			;8316
	ld e,020h		;8317   ; los caracteres 0x20 a 0x43
	ld hl,(0e90bh)		;8319   ; el dibujo del contrario
	call pinta_dibujo		;831c   ; un dibujo HL de 6 x 6 en la casilla BC, con los caracteres desde el E
	pop bc			;831f
	ret			;8320
quita_chispazo:
	ld a,(hl)			;8321
	ld c,a			;8322
	ld b,000h		;8323
	ld hl,01b64h		;8325   ; el sprite 25, o el 26
	add hl,bc			;8328
	ld e,0bfh		;8329   ; por debajo de la pantalla
	call escribe_en_las_dos		;832b   ; E en el sitio HL de las dos tablas de sprites
	ret			;832e
pinta_chispazo:
	ld (0eaf0h),hl		;832f   ; guarda el chispazo
	push hl			;8332
	inc hl			;8333
	inc hl			;8334
	inc hl			;8335
	ld e,(hl)			;8336
	ld hl,(0eaf0h)		;8337   ; el chispazo
	ld a,(hl)			;833a
	ld c,a			;833b
	ld b,000h		;833c
	ld hl,01b64h		;833e   ; el sprite 25, o el 26
	add hl,bc			;8341
	ld (0eaf2h),hl		;8342   ; guarda el sitio en la tabla de sprites
	call escribe_en_las_dos		;8345   ; E en el sitio HL de las dos tablas de sprites
	pop de			;8348
	ld hl,00002h		;8349   ; la x
	add hl,de			;834c
	ld a,(hl)			;834d
	ld hl,0e8f5h		;834e   ; la x de la ventana sobre el pasillo
	sub (hl)			;8351
	ld hl,00004h		;8352   ; la x dentro de la ventana
	add hl,de			;8355
	ld (hl),a			;8356
	add a,a			;8357   ; la x, por cuatro
	add a,a			;8358
	push de			;8359
	ld e,a			;835a
	ld hl,(0eaf2h)		;835b   ; el sitio en la tabla de sprites
	inc hl			;835e
	ld (0eaf2h),hl		;835f   ; guarda el sitio en la tabla de sprites
	call escribe_en_las_dos		;8362   ; E en el sitio HL de las dos tablas de sprites
	pop de			;8365
	ld hl,00008h		;8366   ; el dibujo
	add hl,de			;8369
	ld a,(hl)			;836a
	ld hl,00007h		;836b   ; el dibujo pintado
	add hl,de			;836e
	ld (hl),a			;836f
	push de			;8370
	ld e,a			;8371
	ld hl,(0eaf2h)		;8372   ; el sitio en la tabla de sprites
	inc hl			;8375
	ld (0eaf2h),hl		;8376   ; guarda el sitio en la tabla de sprites
	call escribe_en_las_dos		;8379   ; E en el sitio HL de las dos tablas de sprites
	pop de			;837c
	ld hl,00005h		;837d   ; el color
	add hl,de			;8380
	ld a,(hl)			;8381
	ld hl,00006h		;8382   ; el color pintado
	add hl,de			;8385
	ld (hl),a			;8386
	ld e,a			;8387
	ld hl,(0eaf2h)		;8388   ; el sitio en la tabla de sprites
	inc hl			;838b
	call escribe_en_las_dos		;838c   ; E en el sitio HL de las dos tablas de sprites
	ret			;838f

; ----------------------------------------------------------------------
; DATOS notas: El periodo de cada nota, de semitono en semitono desde un do
;   grave
;   0x8390..0x8410  (128 bytes)

; ----------------------------------------------------------------------
; ===== LA MUSICA Y LOS EFECTOS =====
; Dos voces de musica en los canales B y C, y los efectos en el A. La musica avanza un paso cada seis interrupciones; los efectos, uno cada ocho.
; ----------------------------------------------------------------------
DATA_notas:
	defw 006aeh,0064eh,005f4h,0059eh,0054dh,00501h,004b9h,00475h,00435h,003f9h,003c0h,0038ah	; 8390
	defw 00357h,00327h,002fah,002cfh,002a7h,00281h,0025dh,0023bh,0021bh,001fch,001e0h,001c5h	; 83a8
	defw 001ach,00194h,0017dh,00168h,00153h,00140h,0012eh,0011dh,0010dh,000feh,000f0h,000e2h	; 83c0
	defw 000d6h,000cah,000beh,000b4h,000aah,000a0h,00097h,0008fh,00087h,0007fh,00078h,00071h	; 83d8
	defw 0006bh,00065h,0005fh,0005ah,00055h,00050h,0004ch,00047h,00043h,00040h,0003ch,00039h	; 83f0
	defw 00035h,00000h,00000h,00000h	; 8408

; ----------------------------------------------------------------------
; DATOS efectos: Los efectos. El primer byte: 0x10 o mas, ruido; si no, tono y
;   el periodo alto. Luego un byte por paso: arriba el tono o el ruido y abajo
;   el volumen; 255 acaba
;   0x8410..0x8521  (273 bytes)
DATA_efectos:
	defb 010h,0efh,0fah,0f4h,0fch,0f8h,0f2h,0fah,0f5h,0f1h,0ffh,001h,04eh,04eh,03ch,02bh	; 8410  ............NN<+
	defb 01ah,009h,018h,027h,016h,005h,014h,023h,012h,001h,0ffh,004h,0cdh,000h,0fdh,000h	; 8420  ...'...#........
	defb 06dh,05ch,04bh,0fah,029h,0f8h,007h,0f6h,0ffh,001h,04eh,03dh,02ch,000h,03bh,02ah	; 8430  m\K.).....N=,.;*
	defb 019h,000h,028h,017h,006h,0ffh,000h,07dh,04dh,06ch,03ch,05bh,02bh,04ah,019h,058h	; 8440  ..(....}Ml<[+J.X
	defb 027h,066h,035h,074h,0ffh,002h,02dh,00ch,02bh,00ah,029h,008h,027h,006h,025h,004h	; 8450  'f5t..-.+.).'.%.
	defb 0ffh,000h,01eh,0fdh,02ch,0fbh,03ah,0f9h,048h,0f7h,056h,0f5h,064h,0f3h,072h,0ffh	; 8460  ....,.:.H.V.d.r.
	defb 007h,0ddh,0dch,000h,0eah,0e9h,000h,0f7h,0f6h,0ffh,010h,0eeh,08eh,04eh,00eh,088h	; 8470  .............N..
	defb 048h,008h,084h,044h,004h,0ffh,000h,08fh,02fh,02fh,000h,08dh,02dh,02dh,000h,08ah	; 8480  H..D....//..--..
	defb 028h,026h,0ffh,002h,00eh,02eh,04eh,02bh,04bh,06bh,048h,068h,088h,065h,085h,0a5h	; 8490  (&....N+KkHh.e..
	defb 0ffh,0efh,0efh,0dfh,0cfh,0bfh,0afh,09fh,08fh,07fh,059h,037h,015h,003h,0ffh,000h	; 84a0  ..........Y7....
	defb 0eeh,000h,0e8h,000h,01dh,000h,017h,000h,07ch,000h,076h,000h,074h,0ffh,000h,03eh	; 84b0  ........|.v.t..>
	defb 05dh,07ch,09bh,03ah,059h,078h,097h,036h,055h,074h,093h,032h,051h,0ffh,010h,0dfh	; 84c0  ]|.:Yx.6Ut.2Q...
	defb 0efh,0efh,0eeh,0ddh,0cch,0aah,099h,077h,055h,0ffh,000h,04fh,000h,01fh,000h,01dh	; 84d0  .......wU..O....
	defb 000h,01ah,0ffh,005h,0efh,0beh,07dh,04ch,01bh,0fdh,0bch,07bh,04ah,029h,0ffh,010h	; 84e0  ......}L...{J)..
	defb 0cfh,09fh,06fh,0fch,0cch,09ch,06ch,0f9h,0c9h,099h,069h,0f5h,0c5h,093h,0ffh,000h	; 84f0  ..o...l...i.....
	defb 0fdh,00dh,0fah,00ah,0f7h,007h,0f4h,004h,0f1h,001h,0ffh,000h,07dh,02dh,08ah,00ah	; 8500  ............}-..
	defb 077h,027h,084h,004h,071h,021h,0ffh,000h,02fh,04eh,03dh,05ch,04bh,06ah,059h,078h	; 8510  w'..q!../N=\KjYx
	defb 0ffh	; 8520

; ----------------------------------------------------------------------
; DATOS efectos_por_bit: Que efecto toca por bit pedido, del 15 al 2: catorce
;   para la pelea y catorce para el vuelo
;   0x8521..0x8559  (56 bytes)
DATA_efectos_por_bit:
	defw 08493h,084a1h,08470h,0847ah,08455h,08461h,08446h,0841bh,0842bh,08439h,08410h,084afh,084afh,08486h	; 8521
	defw 084beh,08486h,084efh,084ceh,084dah,084ffh,0850bh,084e3h,08517h,00000h,00000h,00000h,00000h,00000h	; 853d

; ----------------------------------------------------------------------
; DATOS partituras: Los trozos de las diez voces y sus listas
;   0x8559..0x87b6  (605 bytes)
DATA_partituras:
	defb 040h,024h,021h,01fh,021h,0ffh,026h,021h,01fh,021h,0ffh,023h,021h,01fh,021h,0ffh	; 8559  @$!.!.&!.!.#!.!.
	defb 022h,021h,01fh,021h,0ffh,028h,023h,021h,020h,021h,020h,01eh,01ch,0ffh,040h,018h	; 8569  "!.!.(#! ! ...@.
	defb 01dh,01ch,01dh,0ffh,017h,01dh,01ch,01dh,0ffh,01ah,01dh,01ch,01dh,0ffh,019h,01dh	; 8579  ................
	defb 01ch,01dh,0ffh,041h,010h,043h,01ch,041h,017h,0ffh,008h,059h,085h,008h,05fh,085h	; 8589  ...A.C.A...Y.._.
	defb 008h,059h,085h,008h,064h,085h,008h,059h,085h,008h,05fh,085h,008h,059h,085h,008h	; 8599  .Y..d..Y.._..Y..
	defb 069h,085h,008h,069h,085h,008h,059h,085h,008h,05fh,085h,008h,06eh,085h,0ffh,000h	; 85a9  i..i..Y.._..n...
	defb 000h,008h,077h,085h,008h,07dh,085h,008h,077h,085h,008h,082h,085h,008h,077h,085h	; 85b9  ..w..}..w.....w.
	defb 008h,07dh,085h,008h,077h,085h,008h,082h,085h,008h,087h,085h,008h,077h,085h,008h	; 85c9  .}..w........w..
	defb 07dh,085h,008h,08ch,085h,0ffh,000h,000h,040h,021h,023h,021h,041h,028h,040h,023h	; 85d9  }.......@!#!A(@#
	defb 021h,01ch,021h,023h,021h,01ch,021h,023h,021h,01ch,0ffh,040h,021h,01ch,021h,023h	; 85e9  !.!#!.!#!..@!.!#
	defb 047h,028h,0ffh,041h,026h,028h,043h,029h,024h,041h,023h,024h,023h,01fh,0ffh,041h	; 85f9  G(.A&(C)$A#$#..A
	defb 026h,028h,043h,029h,02dh,041h,02bh,026h,024h,023h,0ffh,041h,026h,024h,043h,026h	; 8609  &(C)-A+&$#.A&$C&
	defb 024h,041h,023h,01fh,021h,023h,0ffh,041h,029h,02bh,043h,02dh,030h,041h,02fh,030h	; 8619  $A#.!#.A)+C-0A/0
	defb 02fh,02bh,04bh,02dh,043h,030h,02fh,02dh,02bh,029h,04bh,02bh,043h,02fh,04bh,02dh	; 8629  /+K-C0/-+)K+C/K-
	defb 043h,02bh,047h,029h,02dh,02ch,02fh,041h,030h,02fh,043h,02dh,041h,02fh,02dh,043h	; 8639  C+G)-,/A0/C-A/-C
	defb 02bh,041h,02dh,02bh,029h,040h,037h,032h,030h,02bh,026h,024h,023h,024h,023h,01fh	; 8649  +A-+)@720+&$#$#.
	defb 0ffh,041h,009h,015h,01ch,015h,0ffh,041h,009h,015h,01ch,015h,009h,015h,01ch,015h	; 8659  .A.....A........
	defb 005h,011h,018h,011h,007h,013h,01ah,013h,0ffh,002h,00eh,015h,00eh,002h,00eh,015h	; 8669  ................
	defb 00eh,007h,013h,01ah,013h,007h,013h,01ah,013h,000h,00ch,013h,00ch,000h,00ch,013h	; 8679  ................
	defb 00ch,005h,011h,018h,011h,005h,011h,018h,011h,00ah,016h,01dh,016h,00ah,016h,01dh	; 8689  ................
	defb 016h,004h,010h,017h,010h,004h,010h,017h,010h,002h,00eh,015h,00eh,004h,010h,017h	; 8699  ................
	defb 010h,005h,011h,018h,011h,007h,013h,01ah,013h,0ffh,004h,0e1h,085h,001h,0f4h,085h	; 86a9  ................
	defb 001h,0fch,085h,001h,0f4h,085h,001h,008h,086h,001h,0f4h,085h,001h,014h,086h,001h	; 86b9  ................
	defb 0f4h,085h,001h,020h,086h,0ffh,000h,000h,008h,05ah,086h,004h,060h,086h,001h,072h	; 86c9  ... .....Z..`..r
	defb 086h,0ffh,000h,000h,09fh,0ffh,041h,01ah,081h,01ah,018h,01ah,01ah,01ah,018h,01ah	; 86d9  ......A.........
	defb 01ah,01ah,018h,01ah,01ah,081h,018h,0ffh,041h,01ah,015h,01ah,015h,018h,01ah,01ah	; 86e9  ........A.......
	defb 015h,018h,01ah,01ah,015h,018h,01ah,015h,018h,0ffh,043h,01dh,01dh,041h,01ch,01ah	; 86f9  ..........C..A..
	defb 018h,018h,018h,01ah,01ah,018h,018h,01ah,015h,017h,043h,018h,018h,041h,017h,015h	; 8709  ..........C..A..
	defb 04fh,041h,015h,01ah,0ffh,043h,00eh,00eh,081h,013h,043h,013h,081h,00eh,043h,00eh	; 8719  OA...C....C...C.
	defb 041h,013h,013h,083h,0ffh,002h,0ddh,086h,002h,0dfh,086h,002h,0dfh,086h,002h,0f1h	; 8729  A...............
	defb 086h,002h,0dfh,086h,002h,0f1h,086h,002h,003h,087h,002h,0ddh,086h,002h,0f1h,086h	; 8739  ................
	defb 002h,0dfh,086h,002h,003h,087h,0ffh,000h,000h,0feh,01eh,087h,0ffh,000h,000h,047h	; 8749  ...............G
	defb 01ch,021h,020h,023h,018h,017h,014h,010h,011h,043h,010h,00eh,04fh,00ch,0ffh,043h	; 8759  .! #.....C..O..C
	defb 015h,017h,018h,01ah,01ch,01dh,01ch,01ah,021h,01ch,01fh,01dh,01ch,01ah,018h,017h	; 8769  ........!.......
	defb 05fh,015h,0ffh,001h,058h,087h,0ffh,000h,000h,001h,068h,087h,0ffh,000h,000h,042h	; 8779  _...X.....h....B
	defb 01fh,024h,023h,01fh,040h,021h,01ah,01fh,045h,026h,042h,028h,04fh,02bh,0ffh,042h	; 8789  .$#.@!..E&B(O+.B
	defb 010h,01ch,01ah,017h,040h,018h,017h,010h,045h,00eh,040h,018h,01fh,024h,04fh,023h	; 8799  ....@...E.@..$O#
	defb 0ffh,001h,088h,087h,0ffh,000h,000h,001h,098h,087h,0ffh,000h,000h	; 87a9  .............

; ----------------------------------------------------------------------
; DATOS musicas: Las cinco musicas, por voz: portada, vuelo, pelea, "GAME
;   OVER" y ganar
;   0x87b6..0x87ca  (20 bytes)
DATA_musicas:
	defw 08593h,086b3h,0872eh,0877ch,087aah	; 87b6
	defw 085bah,086d1h,08752h,08782h,087b0h	; 87c0

; ======================================================================
; CODIGO 0x87ca..0x8a87  (701 bytes)
; ======================================================================


calla_todo:
	call calla_psg		;87ca   ; el PSG, como al encender
	ld hl,00000h		;87cd   ; no suena ni se pide nada
	ld (0eaf6h),hl		;87d0   ; guarda el efecto que suena
	ld (0eaf4h),hl		;87d3   ; guarda los efectos pedidos, uno por bit
	ld a,l			;87d6
	ld (0eafeh),a		;87d7   ; guarda la musica que suena
	ld (0eafdh),a		;87da   ; guarda la musica pedida
	ret			;87dd
avanza_voz:		; Lee la partitura de una voz hasta la nota siguiente; devuelve 1 al acabar el trozo
	ld c,l			;87de
	ld b,h			;87df
lee_la_nota:
	ld l,c			;87e0
	ld h,b			;87e1
	ld e,(hl)			;87e2
	inc hl			;87e3
	ld d,(hl)			;87e4
	inc de			;87e5   ; un byte adelante
	ld (hl),d			;87e6
	dec hl			;87e7
	ld (hl),e			;87e8
	dec de			;87e9
	ld a,(de)			;87ea
	push af			;87eb
	and 0c0h		;87ec   ; los dos bits altos: que es
	ld l,a			;87ee
	pop af			;87ef
	push af			;87f0
	and 03fh		;87f1   ; los seis bajos: nota o duracion
	ld e,a			;87f3
	ld a,e			;87f4
	ld (0eb16h),a		;87f5   ; guarda la nota
	pop af			;87f8
	inc a			;87f9   ; 255: fin del trozo
	jp nz,es_una_duracion		;87fa
	ld a,001h		;87fd
	ret			;87ff
es_una_duracion:
	ld a,l			;8800
	cp 040h		;8801   ; 0x40 o mas: cambia la duracion
	jp c,es_una_nota		;8803   ; es una nota
	ld a,l			;8806
	ld hl,00002h		;8807   ; lo que queda de nota
	add hl,bc			;880a
	ld (hl),e			;880b
	ld hl,00003h		;880c   ; lo que dura la nota
	add hl,bc			;880f
	ld (hl),e			;8810
	cp 080h		;8811   ; 0x80: ademas es un silencio
	jp nz,lee_la_nota		;8813   ; sigue leyendo
	ld hl,00006h		;8816   ; la voz: 1 o 2
	add hl,bc			;8819
	ld a,(hl)			;881a
	add a,008h		;881b
	ld e,000h		;881d   ; volumen cero
	call escribe_psg		;881f   ; E, en el registro A del PSG
	xor a			;8822
	ret			;8823
es_una_nota:
	inc l			;8824
	dec l			;8825
	jp nz,lee_la_nota		;8826   ; otra marca: sigue leyendo
	ld hl,00006h		;8829   ; la voz: 1 o 2
	add hl,bc			;882c
	ld a,(hl)			;882d
	ld (0eb15h),a		;882e   ; guarda el registro de la voz
	add a,008h		;8831
	ld e,008h		;8833   ; el volumen de partida: 8
	push bc			;8835
	call escribe_psg		;8836   ; E, en el registro A del PSG
	ld hl,(0eb16h)		;8839   ; la nota
	ld h,000h		;883c
	add hl,hl			;883e   ; su periodo
	ld bc,08390h		;883f   ; el periodo de cada nota, de semitono en semitono desde un do grave
	add hl,bc			;8842
	ld e,(hl)			;8843
	inc hl			;8844
	ld d,(hl)			;8845
	push de			;8846
	ld a,(0eb15h)		;8847   ; el registro de la voz
	add a,a			;884a   ; dos registros por voz
	ld (0eb15h),a		;884b   ; guarda el registro de la voz
	call escribe_psg		;884e   ; E, en el registro A del PSG
	pop de			;8851   ; la mitad alta
	ld e,d			;8852
	ld a,(0eb15h)		;8853   ; el registro de la voz
	inc a			;8856
	call escribe_psg		;8857   ; E, en el registro A del PSG
	pop bc			;885a
	ld hl,00003h		;885b   ; y a contar lo que dure
	add hl,bc			;885e
	ld a,(hl)			;885f
	ld hl,00002h		;8860   ; lo que queda de nota
	add hl,bc			;8863
	ld (hl),a			;8864
	xor a			;8865
	ret			;8866
lee_la_lista:		; El paso siguiente de la lista de trozos; devuelve 1 si no hay mas
	push hl			;8867
	ld bc,00007h		;8868   ; por donde va la lista
	add hl,bc			;886b
	ld a,(hl)			;886c
	inc hl			;886d
	ld h,(hl)			;886e
	ld l,a			;886f
	ld a,(hl)			;8870   ; cuantas veces
	pop hl			;8871
	push hl			;8872
	ld bc,00007h		;8873   ; por donde va la lista
	add hl,bc			;8876
	push af			;8877
	ld e,(hl)			;8878
	ld a,e			;8879
	add a,003h		;887a   ; tres bytes adelante
	ld (hl),a			;887c
	inc hl			;887d
	ld d,(hl)			;887e
	ld a,d			;887f
	adc a,000h		;8880
	ld (hl),a			;8882
	inc de			;8883
	ex de,hl			;8884   ; donde empieza el trozo
	ld e,(hl)			;8885
	inc hl			;8886
	ld d,(hl)			;8887
	pop af			;8888
	pop hl			;8889
	cp 0ffh		;888a   ; 255: fin de la lista
	jp nz,trozo_listo		;888c
	ld a,001h		;888f
	ret			;8891
trozo_listo:
	push hl			;8892
	ld (hl),e			;8893
	inc hl			;8894
	ld (hl),d			;8895   ; una repeticion menos
	dec a			;8896
	pop hl			;8897
	inc hl			;8898
	inc hl			;8899
	inc hl			;889a
	inc hl			;889b
	ld (hl),a			;889c
	xor a			;889d
	ret			;889e
paso_de_la_musica:
	xor a			;889f
	ld (0eb19h),a		;88a0   ; cual de las dos voces: a cero
	ld hl,0eaffh		;88a3   ; las dos voces de la musica
	ld (0eb17h),hl		;88a6   ; guarda la voz que se mira
paso_de_voz:
	cp 002h		;88a9   ; dos voces
	ret nc			;88ab   ; ya estan las dos
	push hl			;88ac
	inc hl			;88ad
	inc hl			;88ae
	dec (hl)			;88af
	ld a,(hl)			;88b0   ; lo que queda de nota
	inc a			;88b1
	pop hl			;88b2
	or a			;88b3
	jp z,nota_acabada		;88b4   ; aun suena
	jp voz_hecha		;88b7
nota_acabada:
	call avanza_voz		;88ba   ; lee la partitura de una voz hasta la nota siguiente
	or a			;88bd
	jp z,voz_hecha		;88be   ; hay otra nota
	ld hl,(0eb17h)		;88c1   ; la voz que se mira
	ex de,hl			;88c4
	ld hl,00004h		;88c5   ; repeticiones que faltan
	add hl,de			;88c8   ; el trozo se ha acabado: una repeticion menos
	dec (hl)			;88c9   ; uno menos
	ld a,(hl)			;88ca
	inc a			;88cb
	jp z,trozo_siguiente		;88cc   ; no quedan: el trozo siguiente
	ld hl,00009h		;88cf   ; otra vez el mismo, desde el principio
	add hl,de			;88d2
	ld c,(hl)			;88d3
	inc hl			;88d4
	ld b,(hl)			;88d5
	ld hl,00007h		;88d6   ; por donde va la lista
	add hl,de			;88d9
	ld (hl),c			;88da
	inc hl			;88db
	ld (hl),b			;88dc
	ld hl,00007h		;88dd   ; por donde va la lista
	add hl,de			;88e0
	push de			;88e1
	ld e,(hl)			;88e2
	ld a,e			;88e3
	add a,003h		;88e4
	ld (hl),a			;88e6
	inc hl			;88e7
	ld d,(hl)			;88e8
	ld a,d			;88e9
	adc a,000h		;88ea
	ld (hl),a			;88ec
	inc de			;88ed
	ex de,hl			;88ee
	ld e,(hl)			;88ef
	inc hl			;88f0
	ld d,(hl)			;88f1
	pop hl			;88f2
	ld (hl),e			;88f3
	inc hl			;88f4
	ld (hl),d			;88f5
	jp primera_nota		;88f6
trozo_siguiente:
	ld hl,00009h		;88f9   ; el principio de la lista
	add hl,de			;88fc
	push de			;88fd
	ld a,(hl)			;88fe
	add a,003h		;88ff
	ld (hl),a			;8901
	inc hl			;8902
	ld a,(hl)			;8903
	adc a,000h		;8904
	ld (hl),a			;8906
	pop de			;8907
	ld l,e			;8908
	ld h,d			;8909
	call lee_la_lista		;890a   ; el paso siguiente de la lista de trozos
	or a			;890d   ; hay mas
	jp z,primera_nota		;890e
	ld e,000h		;8911   ; fin: callan las dos voces
	ld a,009h		;8913
	call escribe_psg		;8915   ; E, en el registro A del PSG
	ld e,000h		;8918
	ld a,00ah		;891a
	call escribe_psg		;891c   ; E, en el registro A del PSG
	xor a			;891f   ; y no suena nada
	ld (0eafeh),a		;8920   ; la musica que suena: a cero
	ret			;8923
primera_nota:
	ld hl,(0eb17h)		;8924   ; la voz que se mira
	call avanza_voz		;8927   ; lee la partitura de una voz hasta la nota siguiente
voz_hecha:
	ld a,(0eb19h)		;892a   ; cual de las dos voces
	inc a			;892d
	ld (0eb19h),a		;892e   ; guarda cual de las dos voces
	ld hl,(0eb17h)		;8931   ; la voz que se mira
	ld bc,0000bh		;8934   ; once bytes por voz
	add hl,bc			;8937
	ld (0eb17h),hl		;8938   ; guarda la voz que se mira
	jp paso_de_voz		;893b   ; y otra vuelta
empieza_musica:		; La musica A: 1 a 5
	ld (0eb1ah),a		;893e   ; guarda la musica que empieza
	ld (0eafeh),a		;8941   ; guarda la musica que suena
	ld c,000h		;8944   ; las dos voces, a cero
	ld de,00016h		;8946   ; 22 bytes: las dos voces
	ld hl,0eaffh		;8949   ; las dos voces de la musica
	call rellena_memoria		;894c   ; DE bytes de valor C desde HL
	xor a			;894f
	ld hl,0eaffh		;8950   ; las dos voces de la musica
prepara_voz:
	ld c,l			;8953
	ld b,h			;8954
	cp 002h		;8955   ; dos voces
	jp nc,primer_paso		;8957
	push bc			;895a
	push af			;895b
	ld a,(0eb1ah)		;895c   ; la musica que empieza
	dec a			;895f
	ld l,a			;8960
	ld h,000h		;8961
	add hl,hl			;8963
	ex de,hl			;8964
	pop af			;8965
	ld l,a			;8966
	ld h,000h		;8967
	add hl,hl			;8969
	ld c,l			;896a
	ld b,h			;896b
	add hl,hl			;896c   ; cinco musicas por voz: diez bytes
	add hl,hl			;896d
	add hl,bc			;896e
	ld bc,087b6h		;896f   ; la tabla
	add hl,bc			;8972
	add hl,de			;8973
	ld e,(hl)			;8974
	inc hl			;8975
	ld d,(hl)			;8976
	pop bc			;8977
	ld hl,00009h		;8978   ; el principio de la lista
	add hl,bc			;897b
	ld (hl),e			;897c
	inc hl			;897d
	ld (hl),d			;897e
	ld hl,00007h		;897f   ; por donde va la lista
	add hl,bc			;8982
	ld (hl),e			;8983
	inc hl			;8984
	ld (hl),d			;8985
	ld hl,00003h		;8986   ; lo que dura la nota
	add hl,bc			;8989
	ld (hl),000h		;898a
	ld hl,00002h		;898c   ; lo que queda de nota
	add hl,bc			;898f
	ld (hl),000h		;8990
	ld hl,00005h		;8992   ; el tope de volumen
	add hl,bc			;8995
	ld (hl),00ch		;8996   ; el tope de volumen: 12
	ld (0eb1bh),a		;8998   ; guarda la voz que se prepara
	inc a			;899b
	ld hl,00006h		;899c   ; la voz: 1 o 2
	add hl,bc			;899f
	ld (hl),a			;89a0
	ld l,c			;89a1
	ld h,b			;89a2
	push bc			;89a3
	call lee_la_lista		;89a4   ; el paso siguiente de la lista de trozos
	ld a,(0eb1bh)		;89a7   ; la voz que se prepara
	inc a			;89aa
	pop bc			;89ab
	ld hl,0000bh		;89ac   ; la voz siguiente
	add hl,bc			;89af
	jp prepara_voz		;89b0   ; y otra vuelta
primer_paso:
	call paso_de_la_musica		;89b3
	ret			;89b6
empieza_efecto:		; El mas importante de los pedidos en HL
	ld (0eb1ch),hl		;89b7   ; guarda los efectos pedidos
	ld hl,08000h		;89ba   ; desde el bit 15
	ld e,000h		;89bd
	ld a,e			;89bf
	ld (0eb1eh),a		;89c0   ; guarda el numero del efecto
mira_bit:
	ld a,l			;89c3
	or h			;89c4
	ret z			;89c5   ; no quedan bits
	ex de,hl			;89c6
	ld hl,(0eb1ch)		;89c7   ; los efectos pedidos
	ex de,hl			;89ca
	ld a,e			;89cb
	and l			;89cc   ; el bit que se prueba, contra los pedidos
	ld c,a			;89cd
	ld a,d			;89ce
	and h			;89cf
	ld b,a			;89d0
	ld a,c			;89d1
	or b			;89d2
	jp z,bit_siguiente		;89d3   ; este no
	ld (0eaf6h),hl		;89d6   ; el que suena, para no dejar que lo pise otro menor
	ld hl,0eafah		;89d9   ; que tabla: 28 bytes cada una
	ld l,(hl)			;89dc
	ld h,000h		;89dd
	add hl,hl			;89df   ; por 4
	add hl,hl			;89e0
	ld c,l			;89e1
	ld b,h			;89e2
	add hl,hl			;89e3
	ld e,l			;89e4
	ld d,h			;89e5
	add hl,hl			;89e6   ; dos bytes por direccion
	add hl,bc			;89e7
	add hl,de			;89e8
	ld bc,08521h		;89e9   ; que efecto toca por bit pedido, del 15 al 2: catorce para la pelea y catorce para el vuelo
	add hl,bc			;89ec
	ex de,hl			;89ed
	ld hl,(0eb1eh)		;89ee   ; el numero del efecto
	ld h,000h		;89f1
	add hl,hl			;89f3
	add hl,de			;89f4
	ld a,(hl)			;89f5
	inc hl			;89f6
	ld h,(hl)			;89f7
	ld l,a			;89f8
	ld (0eaf8h),hl		;89f9   ; guarda por donde va el efecto
	ld hl,(0eaf8h)		;89fc   ; por donde va el efecto
	ld a,(hl)			;89ff
	ld (0eb1eh),a		;8a00   ; guarda el numero del efecto
	and 0f0h		;8a03   ; 0x10 o mas: es de ruido
	jp z,es_de_tono		;8a05   ; de tono
	ld a,001h		;8a08
	ld (0eafbh),a		;8a0a   ; si el efecto es de ruido: 1
	ld e,0b1h		;8a0d   ; mezclador: solo ruido en el canal A
	ld a,007h		;8a0f   ; el mezclador
	call escribe_psg		;8a11   ; E, en el registro A del PSG
	jp primer_paso_del_efecto		;8a14
es_de_tono:
	xor a			;8a17
	ld (0eafbh),a		;8a18   ; si el efecto es de ruido: a cero
	ld e,0b8h		;8a1b   ; mezclador: solo tono en el A
	ld a,007h		;8a1d   ; el mezclador
	call escribe_psg		;8a1f   ; E, en el registro A del PSG
	ld a,(0eb1eh)		;8a22   ; el numero del efecto
	and 00fh		;8a25   ; el periodo alto
	ld e,a			;8a27
	ld a,001h		;8a28   ; el periodo alto del canal A
	call escribe_psg		;8a2a   ; E, en el registro A del PSG
primer_paso_del_efecto:
	call paso_del_efecto		;8a2d
	ret			;8a30
bit_siguiente:
	ld b,001h		;8a31   ; el bit de al lado
	call divide_por_dos		;8a33   ; HL partido por dos B veces
	ld a,(0eb1eh)		;8a36   ; el numero del efecto
	ld e,a			;8a39
	inc e			;8a3a   ; y el efecto siguiente
	ld a,e			;8a3b
	ld (0eb1eh),a		;8a3c   ; guarda el numero del efecto
	jp mira_bit		;8a3f   ; y otra vuelta
paso_del_efecto:
	ld hl,(0eaf8h)		;8a42   ; por donde va el efecto
	inc hl			;8a45
	ld (0eaf8h),hl		;8a46   ; guarda por donde va el efecto
	ld l,(hl)			;8a49
	ld a,l			;8a4a
	inc a			;8a4b
	jp nz,suena_el_paso		;8a4c   ; 255: se acabo
	ld hl,00000h		;8a4f   ; no suena nada
	ld (0eaf6h),hl		;8a52   ; guarda el efecto que suena
	ld e,000h		;8a55   ; volumen cero
	ld a,008h		;8a57   ; el volumen del canal A
	call escribe_psg		;8a59   ; E, en el registro A del PSG
	ret			;8a5c
suena_el_paso:
	ld a,(0eafbh)		;8a5d   ; si el efecto es de ruido
	ld h,l			;8a60
	push hl			;8a61
	or a			;8a62
	jp z,paso_de_tono		;8a63   ; es de tono
	ld a,l			;8a66
	rrca			;8a67   ; el tono del ruido, los cinco bits altos
	rrca			;8a68
	rrca			;8a69
	and 01fh		;8a6a
	ld e,a			;8a6c
	ld a,006h		;8a6d   ; el periodo del ruido
	call escribe_psg		;8a6f   ; E, en el registro A del PSG
	jp volumen_del_paso		;8a72
paso_de_tono:
	ld a,l			;8a75
	and 0f0h		;8a76   ; el periodo bajo, de 16 en 16
	ld e,a			;8a78
	xor a			;8a79
	call escribe_psg		;8a7a   ; E, en el registro A del PSG
volumen_del_paso:
	pop af			;8a7d
	and 00fh		;8a7e   ; el volumen, los cuatro bajos
	ld e,a			;8a80
	ld a,008h		;8a81   ; el volumen del canal A
	call escribe_psg		;8a83   ; E, en el registro A del PSG
	ret			;8a86

; ----------------------------------------------------------------------
; DATOS dibujo_8A87: El jugador: en guardia
;   0x8a87..0x8b73  (236 bytes)
DATA_dibujo_8A87:
	defb 000h,000h,0ffh,0ffh,000h,000h	; 8a87
	defb 000h,070h,0ffh,0ffh,070h,000h	; 8a8d
	defb 000h,050h,0ffh,070h,0ffh,000h	; 8a93
	defb 000h,000h,070h,070h,050h,000h	; 8a99
	defb 000h,000h,070h,070h,000h,000h	; 8a9f
	defb 000h,000h,0ffh,0ffh,000h,000h	; 8aa5
	defb 003h,00fh,01fh,018h,01ch,01eh,00eh,006h	; 8aab  ........
	defb 0c0h,080h,0e0h,000h,000h,0c0h,0c0h,080h	; 8ab3  ........
	defb 001h,003h,000h,003h,007h,00fh,01fh,00fh	; 8abb  ........
	defb 0f8h,0f7h,077h,0afh,0afh,0dch,0b3h,00fh	; 8ac3  ..w.....
	defb 07ch,07eh,0bch,0ddh,0ebh,037h,0d7h,0e3h	; 8acb  |~...7..
	defb 000h,000h,000h,000h,080h,080h,0c0h,0c0h	; 8ad3  ........
	defb 038h,03eh,03fh,03fh,01fh,007h,001h,000h	; 8adb  8>??....
	defb 01fh,01ch,0e0h,0a7h,0efh,0afh,0efh,000h	; 8ae3  ........
	defb 0e1h,021h,0c0h,040h,040h,020h,060h,0f0h	; 8aeb  .!.@@ `.
	defb 0c0h,070h,0f0h,0f8h,0f8h,0fch,07ch,07ah	; 8af3  .p....|z
	defb 07dh,07ch,07dh,07dh,07ch,03ch,030h,02ch	; 8afb  }|}}|<0,
	defb 070h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,068h	; 8b03  p......h
	defb 02eh,038h,006h,01eh,00eh,000h,000h,000h	; 8b0b  .8......
	defb 01ch,03ch,03ch,03ch,03ch,03ch,07ch,078h	; 8b13  .<<<<<|x
	defb 058h,038h,078h,078h,078h,078h,0f8h,0f8h	; 8b1b  X8xxxx..
	defb 078h,078h,0f9h,0c1h,070h,0f0h,0f8h,0fch	; 8b23  xx..p...
	defb 0f8h,0f8h,0f8h,0c0h,070h,07ch,07eh,07fh	; 8b2b  ....p|~.
	defb 0f0h,050h,070h,050h,050h,050h,050h,050h	; 8b33  .PpPPPPP
	defb 0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,070h,050h	; 8b3b  ......pP
	defb 0f0h,070h,070h,070h,070h,070h,070h,070h	; 8b43  .ppppppp
	defb 0f0h,070h,070h,070h,070h,070h,070h,070h	; 8b4b  .ppppppp
	defb 070h,070h,050h,050h,050h,050h,050h,050h	; 8b53  ppPPPPPP
	defb 070h,050h,050h,050h,050h,050h,050h,050h	; 8b5b  pPPPPPPP
	defb 070h,070h,070h,070h,0f0h,050h,050h,050h	; 8b63  pppp.PPP
	defb 070h,070h,070h,070h,0f0h,050h,050h,050h	; 8b6b  pppp.PPP

; ----------------------------------------------------------------------
; DATOS dibujo_8B73: El jugador: dando un paso, y armando los golpes bajo y
;   alto
;   0x8b73..0x8c8f  (284 bytes)
DATA_dibujo_8B73:
	defb 000h,000h,0ffh,0f0h,000h,000h	; 8b73
	defb 000h,070h,0ffh,0ffh,000h,000h	; 8b79
	defb 000h,0ffh,0ffh,070h,0ffh,000h	; 8b7f
	defb 000h,050h,0ffh,070h,050h,000h	; 8b85
	defb 000h,070h,070h,070h,070h,000h	; 8b8b
	defb 000h,0ffh,050h,0ffh,0ffh,000h	; 8b91
	defb 000h,000h,000h,003h,00fh,01fh,018h,01ch	; 8b97  ........
	defb 000h,000h,000h,0c0h,080h,0e0h,000h,000h	; 8b9f  ........
	defb 000h,000h,000h,001h,003h,000h,003h,007h	; 8ba7  ........
	defb 01eh,00eh,006h,0f8h,0f7h,077h,0afh,0afh	; 8baf  .....w..
	defb 0c0h,0c0h,080h,07ch,07eh,0bch,0ddh,0ebh	; 8bb7  ...|~...
	defb 00fh,01fh,00fh,038h,03eh,03fh,03fh,01fh	; 8bbf  ...8>??.
	defb 0ceh,0d9h,007h,01fh,01ch,0e0h,0a7h,0efh	; 8bc7  ........
	defb 037h,0d7h,0e3h,0e1h,020h,0c0h,040h,040h	; 8bcf  7... .@@
	defb 080h,0c0h,0c0h,0c0h,070h,0f0h,0f8h,0f8h	; 8bd7  ....p...
	defb 007h,001h,000h,000h,000h,000h,000h,000h	; 8bdf  ........
	defb 0afh,0efh,000h,07dh,07ch,0fch,0f8h,0f8h	; 8be7  ...}|...
	defb 020h,070h,0f8h,07ch,0feh,07fh,03fh,01fh	; 8bef   p.|..?.
	defb 0fch,07ch,07ah,02eh,038h,006h,01eh,00eh	; 8bf7  .|z.8...
	defb 001h,001h,000h,001h,007h,007h,00fh,00fh	; 8bff  ........
	defb 0f0h,090h,060h,0e0h,0c0h,0c0h,080h,080h	; 8c07  ..`.....
	defb 006h,001h,003h,003h,003h,003h,007h,007h	; 8c0f  ........
	defb 0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h	; 8c17  ........
	defb 01fh,01fh,03eh,030h,00eh,01eh,01fh,01fh	; 8c1f  ..>0....
	defb 000h,000h,000h,000h,000h,000h,000h,080h	; 8c27  ........
	defb 007h,007h,00fh,00eh,003h,003h,003h,003h	; 8c2f  ........
	defb 0c0h,0c0h,0c0h,000h,080h,0e0h,0f0h,0f8h	; 8c37  ........
	defb 0f0h,050h,070h,0f0h,050h,070h,050h,050h	; 8c3f  .Pp.PpPP
	defb 050h,050h,050h,0f0h,070h,070h,070h,070h	; 8c47  PPP.pppp
	defb 070h,050h,050h,0f0h,070h,070h,070h,070h	; 8c4f  pPP.pppp
	defb 070h,070h,070h,050h,050h,050h,050h,050h	; 8c57  pppPPPPP
	defb 070h,070h,070h,070h,070h,050h,050h,050h	; 8c5f  pppppPPP
	defb 070h,070h,070h,070h,050h,050h,050h,050h	; 8c67  ppppPPPP
	defb 050h,050h,070h,070h,070h,070h,070h,070h	; 8c6f  PPpppppp
	defb 070h,070h,070h,070h,0f0h,050h,050h,050h	; 8c77  pppp.PPP
	defb 070h,070h,070h,070h,0f0h,050h,050h,050h	; 8c7f  pppp.PPP
	defb 070h,070h,070h,0f0h,0f0h,050h,050h,050h	; 8c87  ppp..PPP

; ----------------------------------------------------------------------
; DATOS dibujo_8C8F: El jugador: cayendo con la patada
;   0x8c8f..0x8d53  (196 bytes)
DATA_dibujo_8C8F:
	defb 000h,000h,0ffh,000h,000h,000h	; 8c8f
	defb 000h,0ffh,0ffh,0ffh,000h,000h	; 8c95
	defb 000h,050h,0ffh,070h,0ffh,050h	; 8c9b
	defb 000h,000h,070h,0ffh,000h,000h	; 8ca1
	defb 000h,000h,0ffh,000h,000h,000h	; 8ca7
	defb 000h,000h,000h,000h,000h,000h	; 8cad
	defb 00eh,03eh,07fh,060h,070h,07bh,03bh,01ah	; 8cb3  .>.`p{;.
	defb 007h,00fh,001h,00eh,01eh,01fh,01eh,01ch	; 8cbb  ........
	defb 0e1h,0ddh,0deh,0bfh,0bfh,060h,0dfh,07fh	; 8cc3  .....`..
	defb 0f0h,0f8h,0f0h,074h,0aeh,0deh,05fh,08fh	; 8ccb  ...t.._.
	defb 018h,03eh,03fh,03fh,01fh,007h,001h,000h	; 8cd3  .>??....
	defb 070h,00fh,0e0h,0a7h,0efh,06fh,0efh,000h	; 8cdb  p....o..
	defb 087h,083h,0b4h,076h,02eh,06eh,06eh,0eeh	; 8ce3  ...v.nn.
	defb 080h,0f0h,0feh,0fdh,07fh,03bh,00eh,002h	; 8ceb  .....;..
	defb 000h,000h,000h,000h,060h,070h,0f0h,0f0h	; 8cf3  ....`p..
	defb 079h,07dh,07ch,07ch,03ch,03eh,03eh,03eh	; 8cfb  y}||<>>>
	defb 0deh,09eh,03eh,03fh,007h,03ch,01eh,007h	; 8d03  ..>?.<..
	defb 03fh,038h,027h,01fh,01eh,018h,000h,000h	; 8d0b  ?8'.....
	defb 0f0h,0f0h,070h,050h,050h,050h,050h,050h	; 8d13  ..pPPPPP
	defb 0f0h,070h,070h,070h,070h,070h,070h,070h	; 8d1b  .ppppppp
	defb 0f0h,070h,070h,070h,070h,070h,070h,070h	; 8d23  .ppppppp
	defb 0f0h,070h,070h,070h,070h,070h,070h,070h	; 8d2b  .ppppppp
	defb 070h,070h,050h,050h,050h,050h,050h,050h	; 8d33  ppPPPPPP
	defb 070h,050h,050h,050h,050h,050h,050h,050h	; 8d3b  pPPPPPPP
	defb 070h,070h,070h,070h,070h,050h,050h,050h	; 8d43  pppppPPP
	defb 070h,070h,050h,050h,050h,050h,070h,070h	; 8d4b  ppPPPPpp

; ----------------------------------------------------------------------
; DATOS dibujo_8D53: El jugador: la patada, ya dada
;   0x8d53..0x8e3f  (236 bytes)
DATA_dibujo_8D53:
	defb 000h,000h,0ffh,000h,000h,000h	; 8d53
	defb 000h,0ffh,0ffh,0ffh,000h,000h	; 8d59
	defb 000h,050h,0ffh,070h,0ffh,050h	; 8d5f
	defb 000h,000h,070h,070h,070h,070h	; 8d65
	defb 000h,000h,070h,0ffh,070h,0ffh	; 8d6b
	defb 000h,000h,000h,000h,000h,000h	; 8d71
	defb 000h,01eh,07ch,0ffh,0c0h,0e0h,0f6h,076h	; 8d77  ..|....v
	defb 000h,007h,00fh,001h,00eh,01eh,01fh,03eh	; 8d7f  .......>
	defb 034h,0e1h,0ddh,0deh,0bfh,0bfh,060h,0dfh	; 8d87  4.....`.
	defb 070h,0f8h,0f0h,074h,0aeh,0deh,0dfh,00fh	; 8d8f  p..t....
	defb 018h,03eh,03fh,03fh,01fh,007h,001h,000h	; 8d97  .>??....
	defb 07fh,07fh,0e0h,0a7h,0efh,06fh,0efh,000h	; 8d9f  .....o..
	defb 0c3h,081h,0c0h,040h,040h,000h,060h,0f0h	; 8da7  ...@@.`.
	defb 080h,0f0h,0feh,0fdh,07fh,03bh,00eh,002h	; 8daf  .....;..
	defb 000h,000h,000h,000h,060h,070h,0f0h,0f0h	; 8db7  ....`p..
	defb 078h,07ch,03eh,03fh,01fh,00fh,00fh,007h	; 8dbf  x|>?....
	defb 0fch,07fh,07fh,03fh,08fh,0c7h,0e1h,0f0h	; 8dc7  ...?....
	defb 000h,000h,0c0h,080h,070h,07eh,07fh,03fh	; 8dcf  ....p~.?
	defb 000h,000h,000h,000h,000h,000h,080h,0e0h	; 8dd7  ........
	defb 003h,001h,000h,000h,000h,000h,000h,000h	; 8ddf  ........
	defb 0f8h,0c0h,0bch,03eh,030h,020h,000h,000h	; 8de7  ...>0 ..
	defb 01fh,007h,003h,001h,000h,000h,000h,000h	; 8def  ........
	defb 0f8h,0f7h,0eeh,0dch,0b8h,010h,000h,000h	; 8df7  ........
	defb 0f0h,0f0h,050h,070h,050h,050h,050h,050h	; 8dff  ..PpPPPP
	defb 070h,0f0h,070h,070h,070h,070h,070h,070h	; 8e07  p.pppppp
	defb 050h,0f0h,070h,070h,070h,070h,070h,070h	; 8e0f  P.pppppp
	defb 0f0h,070h,070h,070h,070h,070h,070h,070h	; 8e17  .ppppppp
	defb 070h,070h,050h,050h,050h,050h,050h,050h	; 8e1f  ppPPPPPP
	defb 070h,050h,050h,050h,050h,050h,050h,050h	; 8e27  pPPPPPPP
	defb 070h,070h,050h,050h,050h,050h,070h,070h	; 8e2f  ppPPPPpp
	defb 070h,050h,050h,050h,050h,050h,070h,070h	; 8e37  pPPPPPpp

; ----------------------------------------------------------------------
; DATOS dibujo_8E3F: El jugador: armando el golpe del boton
;   0x8e3f..0x8f13  (212 bytes)
DATA_dibujo_8E3F:
	defb 000h,000h,0ffh,000h,000h,000h	; 8e3f
	defb 000h,0ffh,0ffh,0ffh,000h,000h	; 8e45
	defb 000h,050h,0ffh,070h,0ffh,000h	; 8e4b
	defb 000h,000h,070h,070h,050h,000h	; 8e51
	defb 000h,000h,070h,0ffh,000h,000h	; 8e57
	defb 000h,000h,0ffh,000h,000h,000h	; 8e5d
	defb 000h,01eh,07ch,0ffh,0c0h,0e0h,0f6h,076h	; 8e63  ..|....v
	defb 000h,007h,00fh,001h,00eh,01eh,01fh,03eh	; 8e6b  .......>
	defb 034h,0e1h,0ddh,0deh,0bfh,0bfh,060h,0dfh	; 8e73  4.....`.
	defb 070h,0f8h,0f0h,074h,0aeh,0deh,0dfh,00fh	; 8e7b  p..t....
	defb 018h,03eh,03fh,03fh,01fh,007h,001h,000h	; 8e83  .>??....
	defb 07fh,070h,00fh,0e0h,0a7h,0efh,06fh,0cfh	; 8e8b  .p....o.
	defb 0c3h,0c1h,080h,040h,018h,078h,078h,0f8h	; 8e93  ...@.xx.
	defb 080h,060h,0f0h,0f8h,0f8h,0fch,07ch,07ah	; 8e9b  .`....|z
	defb 000h,07ch,07ch,07ch,07ch,03ch,024h,018h	; 8ea3  .||||<$.
	defb 078h,078h,078h,07ch,07ch,07ch,0fch,0feh	; 8eab  xxx|||..
	defb 02eh,038h,006h,01eh,00eh,000h,000h,000h	; 8eb3  .8......
	defb 03ch,03ch,03ch,03ch,03ch,03ch,03ch,03ch	; 8ebb  <<<<<<<<
	defb 0e6h,038h,038h,07ch,07ch,01eh,000h,000h	; 8ec3  .88||...
	defb 07eh,07eh,07eh,066h,018h,03ch,03ch,07eh	; 8ecb  ~~~f.<<~
	defb 0f0h,0f0h,050h,070h,050h,050h,050h,050h	; 8ed3  ..PpPPPP
	defb 070h,0f0h,070h,070h,070h,070h,070h,070h	; 8edb  p.pppppp
	defb 050h,0f0h,070h,070h,070h,070h,070h,070h	; 8ee3  P.pppppp
	defb 0f0h,070h,070h,070h,070h,070h,070h,070h	; 8eeb  .ppppppp
	defb 070h,070h,070h,050h,050h,050h,050h,050h	; 8ef3  pppPPPPP
	defb 070h,050h,050h,050h,050h,050h,050h,050h	; 8efb  pPPPPPPP
	defb 070h,0f0h,050h,050h,050h,050h,070h,070h	; 8f03  p.PPPPpp
	defb 070h,070h,070h,070h,0f0h,050h,050h,050h	; 8f0b  pppp.PPP

; ----------------------------------------------------------------------
; DATOS dibujo_8F13: El jugador: el golpe del boton
;   0x8f13..0x8ff7  (228 bytes)
DATA_dibujo_8F13:
	defb 000h,0ffh,000h,000h,070h,050h	; 8f13
	defb 070h,0ffh,0ffh,070h,070h,070h	; 8f19
	defb 070h,0ffh,0ffh,070h,070h,000h	; 8f1f
	defb 000h,050h,070h,000h,000h,000h	; 8f25
	defb 000h,000h,070h,000h,000h,000h	; 8f2b
	defb 000h,000h,0ffh,000h,000h,000h	; 8f31
	defb 000h,000h,000h,004h,01ch,03fh,07ch,078h	; 8f37  .....?|x
	defb 000h,000h,000h,000h,000h,000h,000h,001h	; 8f3f  ........
	defb 000h,000h,000h,000h,018h,03ch,0deh,0e7h	; 8f47  .....<..
	defb 000h,000h,000h,000h,000h,003h,007h,000h	; 8f4f  ........
	defb 061h,07bh,03dh,01ch,0e3h,0efh,0f7h,0f7h	; 8f57  a{=.....
	defb 000h,08fh,03fh,07eh,0bdh,0cdh,0e0h,01ch	; 8f5f  ..?~....
	defb 000h,000h,060h,0f0h,0f9h,0fbh,037h,000h	; 8f67  ..`...7.
	defb 003h,007h,00fh,01fh,0bfh,07fh,07ch,078h	; 8f6f  ......|x
	defb 0f9h,0fch,0f0h,0c0h,080h,000h,000h,000h	; 8f77  ........
	defb 007h,007h,007h,003h,003h,000h,000h,000h	; 8f7f  ........
	defb 00eh,0c5h,0c1h,0c2h,01fh,0ffh,0ffh,0ffh	; 8f87  ........
	defb 0feh,0f1h,08eh,0deh,0deh,06dh,0e3h,01fh	; 8f8f  .....m..
	defb 007h,09fh,07fh,0ffh,0feh,0fch,070h,000h	; 8f97  ......p.
	defb 070h,080h,0c0h,080h,000h,000h,000h,000h	; 8f9f  p.......
	defb 07eh,000h,000h,000h,000h,000h,000h,000h	; 8fa7  ~.......
	defb 03fh,03fh,07eh,07eh,07eh,07ch,04ch,030h	; 8faf  ??~~~|L0
	defb 078h,07ch,07ch,07ch,07ch,07ch,07ch,07ch	; 8fb7  x|||||||
	defb 07eh,07eh,07eh,072h,00ch,01eh,03eh,07eh	; 8fbf  ~~~r..>~
	defb 0f0h,0f0h,0f0h,0f0h,0f0h,070h,050h,050h	; 8fc7  .....pPP
	defb 050h,050h,050h,050h,0f0h,070h,070h,070h	; 8fcf  PPPP.ppp
	defb 050h,0f0h,070h,070h,070h,070h,070h,070h	; 8fd7  P.pppppp
	defb 070h,070h,070h,050h,050h,050h,050h,050h	; 8fdf  pppPPPPP
	defb 070h,070h,050h,050h,050h,050h,050h,070h	; 8fe7  ppPPPPPp
	defb 070h,070h,070h,070h,0f0h,050h,050h,050h	; 8fef  pppp.PPP

; ----------------------------------------------------------------------
; DATOS dibujo_8FF7: El jugador: el golpe bajo
;   0x8ff7..0x90d3  (220 bytes)
DATA_dibujo_8FF7:
	defb 000h,000h,000h,000h,000h,000h	; 8ff7
	defb 000h,000h,0ffh,0f0h,000h,000h	; 8ffd
	defb 000h,000h,0ffh,0ffh,050h,050h	; 9003
	defb 000h,000h,070h,070h,050h,050h	; 9009
	defb 000h,070h,070h,070h,070h,000h	; 900f
	defb 050h,070h,070h,0ffh,050h,000h	; 9015
	defb 000h,000h,000h,003h,00fh,01fh,01ch,01eh	; 901b  ........
	defb 000h,000h,000h,080h,080h,0e0h,000h,000h	; 9023  ........
	defb 01fh,00fh,007h,03bh,01bh,02bh,06dh,0deh	; 902b  ...;.+m.
	defb 040h,040h,000h,0f0h,09fh,07fh,07fh,07fh	; 9033  @@......
	defb 000h,000h,000h,000h,07fh,07fh,07fh,07fh	; 903b  ........
	defb 000h,000h,000h,000h,0deh,05fh,0dfh,05fh	; 9043  ....._._
	defb 0dfh,0deh,0ddh,0dbh,05bh,004h,03fh,003h	; 904b  ....[.?.
	defb 0bch,040h,0e0h,0e0h,000h,080h,080h,080h	; 9053  .@......
	defb 07fh,000h,000h,000h,000h,000h,000h,000h	; 905b  ........
	defb 0c6h,000h,000h,000h,000h,000h,000h,000h	; 9063  ........
	defb 000h,000h,000h,000h,000h,000h,000h,0c0h	; 906b  ........
	defb 01ch,03eh,03eh,07eh,07eh,07ch,07ch,078h	; 9073  .>>~~||x
	defb 0bfh,0bdh,07dh,0fbh,0f7h,007h,00fh,00fh	; 907b  ..}.....
	defb 040h,0c0h,0c0h,0c0h,080h,080h,080h,080h	; 9083  @.......
	defb 000h,007h,007h,007h,007h,007h,006h,004h	; 908b  ........
	defb 0ffh,0ffh,07fh,07fh,07fh,070h,000h,000h	; 9093  .....p..
	defb 090h,0e0h,0f0h,0f0h,000h,000h,000h,000h	; 909b  ........
	defb 01fh,01fh,03fh,078h,01ch,01fh,01fh,01fh	; 90a3  ..?x....
	defb 000h,000h,000h,000h,000h,000h,080h,0c0h	; 90ab  ........
	defb 0f0h,050h,070h,0f0h,050h,070h,050h,050h	; 90b3  .Pp.PpPP
	defb 050h,050h,050h,0f0h,070h,070h,070h,070h	; 90bb  PPP.pppp
	defb 070h,050h,050h,0f0h,070h,070h,070h,070h	; 90c3  pPP.pppp
	defb 070h,070h,070h,070h,0f0h,050h,050h,050h	; 90cb  pppp.PPP

; ----------------------------------------------------------------------
; DATOS dibujo_90D3: El jugador: el golpe alto
;   0x90d3..0x91b7  (228 bytes)
DATA_dibujo_90D3:
	defb 000h,000h,0ffh,0f0h,000h,000h	; 90d3
	defb 000h,000h,0ffh,0ffh,050h,050h	; 90d9
	defb 000h,000h,070h,070h,000h,000h	; 90df
	defb 000h,000h,070h,070h,000h,000h	; 90e5
	defb 000h,070h,070h,070h,070h,000h	; 90eb
	defb 000h,0ffh,050h,0ffh,0ffh,000h	; 90f1
	defb 000h,000h,000h,003h,00fh,01fh,01ch,01eh	; 90f7  ........
	defb 000h,000h,000h,080h,080h,0e0h,000h,000h	; 90ff  ........
	defb 01fh,00fh,007h,03bh,01bh,02bh,06dh,0deh	; 9107  ...;.+m.
	defb 040h,040h,000h,0f0h,09eh,07eh,07fh,07fh	; 910f  @@...~..
	defb 000h,001h,01fh,0ffh,0ffh,0ffh,07eh,060h	; 9117  ......~`
	defb 00eh,0dfh,05fh,0dfh,046h,0c0h,000h,000h	; 911f  .._.F...
	defb 0dfh,0deh,0ddh,0dbh,05bh,004h,01fh,001h	; 9127  ....[...
	defb 0bch,040h,0e0h,0e0h,000h,0c0h,0c0h,0c0h	; 912f  .@......
	defb 01eh,01fh,01fh,03fh,03fh,03eh,07eh,07ch	; 9137  ...??>~|
	defb 020h,0b0h,0b8h,07ch,07eh,07fh,03fh,01fh	; 913f   ..|~.?.
	defb 000h,000h,000h,001h,003h,007h,00fh,00fh	; 9147  ........
	defb 064h,018h,078h,0f0h,0e0h,0e0h,0c0h,080h	; 914f  d.x.....
	defb 006h,001h,003h,003h,003h,003h,007h,007h	; 9157  ........
	defb 0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h	; 915f  ........
	defb 01fh,01fh,03eh,030h,00ch,03eh,03fh,03fh	; 9167  ..>0.>??
	defb 000h,000h,000h,000h,000h,000h,000h,080h	; 916f  ........
	defb 007h,007h,00fh,00eh,003h,003h,003h,003h	; 9177  ........
	defb 0c0h,0c0h,0c0h,000h,080h,0e0h,0f0h,0f8h	; 917f  ........
	defb 0f0h,050h,070h,0f0h,050h,070h,050h,050h	; 9187  .Pp.PpPP
	defb 050h,050h,050h,0f0h,070h,070h,070h,070h	; 918f  PPP.pppp
	defb 070h,050h,050h,0f0h,070h,070h,070h,070h	; 9197  pPP.pppp
	defb 070h,070h,070h,070h,0f0h,050h,050h,050h	; 919f  pppp.PPP
	defb 070h,070h,070h,070h,0f0h,050h,050h,050h	; 91a7  pppp.PPP
	defb 070h,070h,070h,0f0h,0f0h,050h,050h,050h	; 91af  ppp..PPP

; ----------------------------------------------------------------------
; DATOS dibujo_91B7: El jugador: agachado
;   0x91b7..0x927b  (196 bytes)
DATA_dibujo_91B7:
	defb 000h,000h,000h,000h,000h,000h	; 91b7
	defb 000h,070h,0ffh,0ffh,000h,000h	; 91bd
	defb 000h,0ffh,070h,0ffh,0ffh,000h	; 91c3
	defb 000h,050h,0ffh,050h,0ffh,0ffh	; 91c9
	defb 000h,000h,000h,000h,000h,000h	; 91cf
	defb 000h,000h,000h,000h,000h,000h	; 91d5
	defb 000h,000h,000h,000h,000h,001h,003h,000h	; 91db  ........
	defb 007h,01fh,017h,018h,01bh,0ebh,0f0h,077h	; 91e3  .......w
	defb 080h,0e0h,0a0h,060h,040h,05ch,03eh,0bch	; 91eb  ...`@\>.
	defb 003h,007h,00fh,01fh,00fh,038h,07ch,07ch	; 91f3  .....8||
	defb 08fh,0afh,077h,078h,07bh,07bh,078h,07dh	; 91fb  ..wx{{x}
	defb 0ddh,0ebh,087h,067h,0e3h,0c0h,033h,0b7h	; 9203  ...g..3.
	defb 000h,080h,0c0h,0c0h,0c0h,0c0h,080h,0c0h	; 920b  ........
	defb 07ch,07ch,07ch,054h,038h,000h,038h,07eh	; 9213  |||T8.8~
	defb 07dh,07ch,07eh,07eh,046h,038h,038h,07dh	; 921b  }|~~F88}
	defb 077h,06fh,01fh,02eh,01ah,06ch,0f0h,0bch	; 9223  wo...l..
	defb 0c0h,0b8h,07fh,0ffh,0ffh,03fh,007h,000h	; 922b  .....?..
	defb 000h,000h,000h,0c0h,0bfh,0beh,018h,000h	; 9233  ........
	defb 0f0h,070h,050h,050h,050h,070h,070h,070h	; 923b  .pPPPppp
	defb 0f0h,070h,050h,050h,050h,070h,070h,070h	; 9243  .pPPPppp
	defb 070h,070h,070h,070h,070h,050h,050h,050h	; 924b  pppppPPP
	defb 070h,070h,070h,070h,070h,070h,050h,050h	; 9253  ppppppPP
	defb 070h,070h,070h,070h,070h,070h,050h,050h	; 925b  ppppppPP
	defb 070h,070h,070h,070h,070h,0f0h,050h,050h	; 9263  ppppp.PP
	defb 050h,070h,070h,070h,070h,070h,070h,050h	; 926b  PppppppP
	defb 0f0h,0f0h,070h,070h,050h,050h,050h,0f0h	; 9273  ..ppPPP.

; ----------------------------------------------------------------------
; DATOS robot_girando: Cuatro dibujos de 32 x 32 en sprites: el salto dando
;   vueltas
;   0x927b..0x947b  (512 bytes)
DATA_robot_girando:
	defb 000h,000h,000h,000h,000h,000h,000h,001h,003h,003h,003h,003h,001h,003h,00bh,01ah	; 927b  ................
	defb 000h,000h,000h,000h,000h,000h,070h,0f0h,0fch,080h,0c0h,0e8h,0e8h,0f0h,080h,060h	; 928b  ......p........`
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 929b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 92ab  ................
	defb 01dh,03dh,03bh,03bh,03bh,003h,03ch,037h,01fh,03fh,03fh,03fh,01eh,000h,000h,000h	; 92bb  .=;;;.<7.???....
	defb 0e8h,0dch,0dch,0ffh,0feh,0ffh,07eh,000h,0e7h,0c7h,083h,003h,003h,002h,000h,000h	; 92cb  ......~.........
	defb 000h,000h,000h,0a0h,0b0h,0b0h,0a0h,000h,080h,0c0h,0c0h,0e0h,0c0h,0feh,0f8h,0e0h	; 92db  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 92eb  ................
	defb 000h,000h,00eh,01fh,01fh,01fh,01fh,00fh,007h,003h,001h,000h,000h,003h,01fh,0ffh	; 92fb  ................
	defb 000h,000h,0deh,0dfh,05fh,0c3h,0bch,0bfh,03fh,07fh,079h,07eh,07fh,07eh,078h,028h	; 930b  ...._...?.y~.~x(
	defb 000h,000h,000h,080h,0c0h,007h,0efh,07dh,079h,0b9h,0b9h,021h,019h,000h,000h,000h	; 931b  .......}y..!....
	defb 000h,000h,000h,000h,000h,000h,080h,080h,0c0h,0c0h,0c0h,000h,000h,000h,000h,000h	; 932b  ................
	defb 0ffh,0fch,060h,060h,020h,020h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 933b  ..``  ..........
	defb 078h,000h,078h,030h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 934b  x.x0............
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 935b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 936b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 937b  ................
	defb 007h,01fh,07fh,003h,003h,003h,001h,001h,000h,005h,00dh,00dh,005h,000h,000h,000h	; 938b  ................
	defb 000h,000h,000h,0c0h,0c0h,0c1h,0e3h,0e7h,000h,07fh,0ffh,07fh,0ffh,003h,03bh,017h	; 939b  ..............;.
	defb 000h,000h,000h,078h,0fch,0fch,0fch,0f8h,06ch,03ch,0c0h,0dch,0dch,0dch,0bch,0b8h	; 93ab  ...x....l<......
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 93bb  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 93cb  ................
	defb 006h,001h,00fh,017h,017h,003h,001h,03fh,00fh,00eh,000h,000h,000h,000h,000h,000h	; 93db  .......?........
	defb 058h,0d0h,0c0h,080h,0c0h,0c0h,0c0h,0c0h,080h,000h,000h,000h,000h,000h,000h,000h	; 93eb  X...............
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 93fb  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 940b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,00ch,01eh,000h,01eh	; 941b  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,004h,004h,006h,006h,007h,03fh,0ffh	; 942b  ..............?.
	defb 000h,000h,000h,000h,003h,003h,003h,001h,001h,000h,000h,000h,000h,000h,000h,000h	; 943b  ................
	defb 000h,000h,080h,098h,084h,09dh,0bdh,0feh,0feh,0f7h,000h,003h,001h,000h,000h,000h	; 944b  ................
	defb 014h,01eh,07eh,0feh,07eh,09eh,0feh,0fch,0fdh,03dh,0c3h,0fah,0fbh,07bh,000h,000h	; 945b  ..~.~....=...{..
	defb 0f8h,0f8h,0c0h,000h,000h,080h,0c0h,0e0h,0f0h,0f8h,0f8h,0f8h,0f8h,070h,000h,000h	; 946b  .............p..

; ----------------------------------------------------------------------
; DATOS dibujo_947B: El jugador: golpeado de cara
;   0x947b..0x9567  (236 bytes)
DATA_dibujo_947B:
	defb 000h,000h,000h,000h,000h,000h	; 947b
	defb 000h,0ffh,000h,000h,000h,000h	; 9481
	defb 070h,0ffh,0ffh,050h,050h,000h	; 9487
	defb 0ffh,0ffh,070h,050h,050h,000h	; 948d
	defb 050h,050h,070h,070h,070h,000h	; 9493
	defb 000h,000h,000h,0ffh,0ffh,000h	; 9499
	defb 000h,000h,000h,000h,000h,004h,01ch,07fh	; 949f  ........
	defb 000h,000h,000h,000h,000h,000h,001h,003h	; 94a7  ........
	defb 0f8h,0e0h,0c2h,0f7h,07ah,018h,0f9h,0f7h	; 94af  ....z...
	defb 000h,000h,000h,000h,000h,0fch,07eh,0bdh	; 94b7  ......~.
	defb 000h,000h,000h,001h,003h,006h,00fh,01fh	; 94bf  ........
	defb 000h,060h,0f0h,078h,0b0h,0c0h,0a0h,0c0h	; 94c7  .`.x....
	defb 000h,003h,007h,00fh,01fh,00fh,03ch,03fh	; 94cf  ......<?
	defb 077h,0afh,0afh,0dch,0b3h,00fh,00fh,0e0h	; 94d7  w.......
	defb 0ddh,0ebh,017h,0f3h,0e0h,018h,0f8h,0c0h	; 94df  ........
	defb 0bfh,0bfh,0beh,0dch,0e0h,000h,000h,000h	; 94e7  ........
	defb 080h,000h,000h,000h,000h,000h,000h,000h	; 94ef  ........
	defb 03fh,03fh,00fh,001h,000h,000h,000h,000h	; 94f7  ??......
	defb 0a7h,0efh,0afh,0efh,000h,000h,000h,000h	; 94ff  ........
	defb 07fh,07fh,07fh,07ch,0e0h,000h,000h,000h	; 9507  ...|....
	defb 0aeh,06fh,067h,0f7h,0f7h,0f3h,0fbh,0fbh	; 950f  .og.....
	defb 000h,000h,000h,080h,080h,0c0h,0c0h,0e0h	; 9517  ........
	defb 0f9h,0fdh,0fdh,0c0h,070h,078h,07ch,07eh	; 951f  ....px|~
	defb 0f0h,0c0h,060h,0feh,0f8h,060h,000h,000h	; 9527  ..`..`..
	defb 070h,0f0h,050h,050h,050h,0f0h,0f0h,050h	; 952f  p.PPP..P
	defb 070h,050h,050h,050h,050h,050h,0f0h,070h	; 9537  pPPPPP.p
	defb 0f0h,0f0h,0f0h,070h,050h,0f0h,070h,070h	; 953f  ...pP.pp
	defb 070h,070h,070h,070h,070h,070h,050h,050h	; 9547  ppppppPP
	defb 070h,070h,070h,070h,070h,070h,070h,050h	; 954f  pppppppP
	defb 070h,070h,070h,070h,0f0h,050h,050h,050h	; 9557  pppp.PPP
	defb 070h,070h,0f0h,050h,050h,050h,050h,050h	; 955f  pp.PPPPP

; ----------------------------------------------------------------------
; DATOS dibujo_9567: El jugador: vencido, de cara
;   0x9567..0x95d3  (108 bytes)
DATA_dibujo_9567:
	defb 000h,000h,000h,000h,000h,000h	; 9567
	defb 000h,000h,000h,000h,000h,000h	; 956d
	defb 000h,000h,000h,000h,000h,000h	; 9573
	defb 000h,000h,000h,000h,000h,000h	; 9579
	defb 000h,000h,000h,000h,000h,000h	; 957f
	defb 050h,070h,0ffh,0ffh,070h,0ffh	; 9585
	defb 000h,026h,0a0h,0e6h,0eeh,0eeh,07ch,03ch	; 958b  .&....|<
	defb 003h,00fh,060h,0eeh,0dfh,0dfh,0dfh,067h	; 9593  ..`....g
	defb 080h,07ah,0c1h,03fh,07fh,07fh,07fh,03fh	; 959b  .z.?...?
	defb 000h,000h,0dfh,0c0h,05eh,0deh,05eh,0ceh	; 95a3  ....^.^.
	defb 000h,07fh,080h,0ffh,07fh,0bfh,0cfh,001h	; 95ab  ........
	defb 000h,0f9h,001h,0e5h,0e5h,0edh,0edh,0ech	; 95b3  ........
	defb 070h,070h,070h,050h,050h,050h,050h,050h	; 95bb  pppPPPPP
	defb 070h,070h,070h,050h,050h,050h,050h,050h	; 95c3  pppPPPPP
	defb 070h,070h,070h,050h,050h,050h,050h,050h	; 95cb  pppPPPPP

; ----------------------------------------------------------------------
; DATOS dibujo_95D3: El jugador: golpeado por la espalda
;   0x95d3..0x968f  (188 bytes)
DATA_dibujo_95D3:
	defb 000h,000h,000h,000h,000h,000h	; 95d3
	defb 000h,000h,0ffh,0f0h,000h,000h	; 95d9
	defb 000h,000h,0ffh,0ffh,000h,000h	; 95df
	defb 000h,000h,070h,0ffh,050h,000h	; 95e5
	defb 050h,070h,070h,050h,050h,000h	; 95eb
	defb 050h,070h,070h,000h,000h,000h	; 95f1
	defb 000h,000h,000h,003h,00fh,01fh,01ch,018h	; 95f7  ........
	defb 000h,000h,080h,080h,0e0h,080h,000h,0c0h	; 95ff  ........
	defb 01eh,00fh,007h,03bh,01bh,00bh,01dh,01eh	; 9607  ...;....
	defb 040h,040h,000h,0f0h,098h,078h,07ch,07ch	; 960f  @@...x||
	defb 01fh,01eh,01dh,01bh,01bh,004h,03fh,003h	; 9617  ......?.
	defb 0beh,05dh,0edh,0e3h,009h,0deh,0cfh,08fh	; 961f  .]......
	defb 000h,0c0h,0f0h,0fch,0f4h,07dh,0abh,097h	; 9627  .....}..
	defb 000h,000h,003h,003h,003h,007h,006h,004h	; 962f  ........
	defb 000h,000h,000h,0b8h,0bfh,07fh,03fh,0c0h	; 9637  ......?.
	defb 01ch,03eh,03eh,07eh,07eh,07ch,07ch,078h	; 963f  .>>~~||x
	defb 087h,005h,003h,000h,001h,000h,000h,000h	; 9647  ........
	defb 043h,0c0h,020h,0f0h,098h,000h,000h,000h	; 964f  C. .....
	defb 000h,007h,007h,007h,007h,007h,006h,004h	; 9657  ........
	defb 0ffh,0ffh,07fh,07fh,07fh,070h,000h,000h	; 965f  .....p..
	defb 090h,0e0h,0f0h,0f0h,000h,000h,000h,000h	; 9667  ........
	defb 0f0h,050h,070h,0f0h,050h,070h,050h,050h	; 966f  .Pp.PpPP
	defb 050h,050h,050h,0f0h,070h,070h,070h,070h	; 9677  PPP.pppp
	defb 050h,050h,050h,0f0h,070h,070h,070h,070h	; 967f  PPP.pppp
	defb 070h,070h,070h,070h,050h,050h,050h,050h	; 9687  ppppPPPP

; ----------------------------------------------------------------------
; DATOS dibujo_968F: El jugador: vencido, de espaldas
;   0x968f..0x96fb  (108 bytes)
DATA_dibujo_968F:
	defb 000h,000h,000h,000h,000h,000h	; 968f
	defb 000h,000h,000h,000h,000h,000h	; 9695
	defb 000h,000h,000h,000h,000h,000h	; 969b
	defb 000h,000h,000h,000h,000h,000h	; 96a1
	defb 000h,000h,000h,000h,000h,000h	; 96a7
	defb 050h,070h,0ffh,0ffh,070h,0ffh	; 96ad
	defb 000h,03ch,07eh,0eeh,0eeh,0e6h,0a0h,026h	; 96b3  .<~....&
	defb 037h,077h,0e1h,0eeh,0dfh,0dfh,0dfh,060h	; 96bb  7w.....`
	defb 0c0h,0fbh,0c0h,03fh,07fh,07fh,07fh,03fh	; 96c3  ...?...?
	defb 000h,0f0h,007h,0c0h,04eh,0deh,05eh,0deh	; 96cb  ....N.^.
	defb 000h,038h,0c7h,03fh,0ffh,0ffh,0ffh,0ffh	; 96d3  .8.?....
	defb 006h,0eeh,0e1h,0edh,0edh,0edh,0e5h,0f4h	; 96db  ........
	defb 070h,070h,070h,050h,050h,050h,050h,050h	; 96e3  pppPPPPP
	defb 070h,070h,070h,050h,050h,050h,050h,050h	; 96eb  pppPPPPP
	defb 070h,070h,070h,050h,050h,050h,050h,050h	; 96f3  pppPPPPP

; ----------------------------------------------------------------------
; DATOS dibujo_96FB: El contrario: el de la clase 0, avanzando
;   0x96fb..0x9807  (268 bytes)
DATA_dibujo_96FB:
	defb 000h,000h,0ffh,0ffh,000h,000h	; 96fb
	defb 000h,0ffh,0ffh,0ffh,000h,000h	; 9701
	defb 000h,0ffh,0ffh,020h,000h,000h	; 9707
	defb 000h,0ffh,0ffh,0ffh,000h,000h	; 970d
	defb 000h,020h,020h,020h,000h,000h	; 9713
	defb 000h,020h,0ffh,0ffh,000h,000h	; 9719
	defb 000h,000h,000h,01eh,07fh,0c0h,09ch,0c0h	; 971f  ........
	defb 000h,000h,000h,000h,080h,0c0h,040h,0c0h	; 9727  ......@.
	defb 000h,000h,000h,00dh,01bh,017h,017h,017h	; 972f  ........
	defb 0f8h,07fh,01fh,0e0h,0c0h,0fch,0ffh,080h	; 9737  ........
	defb 0c0h,080h,000h,0e8h,0f4h,0fah,0fah,0fah	; 973f  ........
	defb 017h,01bh,01ch,01dh,018h,018h,018h,008h	; 9747  ........
	defb 0fch,0e0h,01fh,01fh,000h,007h,000h,07fh	; 974f  ........
	defb 0fah,0f4h,00ch,0ech,01ch,0cch,00ch,088h	; 9757  ........
	defb 010h,018h,018h,008h,00ch,00ch,00ch,00ch	; 975f  ........
	defb 00eh,071h,0f7h,0f7h,0f7h,0f7h,0f3h,073h	; 9767  .q.....s
	defb 004h,08ch,08ch,086h,086h,0c6h,0c6h,0c6h	; 976f  ........
	defb 000h,00ah,00ah,00ah,012h,014h,014h,000h	; 9777  ........
	defb 071h,071h,031h,000h,030h,070h,060h,0e0h	; 977f  qq1.0p`.
	defb 0c0h,0c5h,0c5h,005h,0c9h,0cah,0cah,0c0h	; 9787  ........
	defb 000h,001h,001h,001h,002h,003h,003h,003h	; 978f  ........
	defb 0c0h,0c0h,080h,080h,000h,000h,0e0h,0e0h	; 9797  ........
	defb 0c0h,0c0h,0c0h,040h,080h,0c0h,0f8h,0f8h	; 979f  ...@....
	defb 020h,020h,020h,0f0h,030h,0c0h,0f0h,0c0h	; 97a7     .0...
	defb 020h,020h,020h,020h,030h,030h,020h,020h	; 97af      00  
	defb 020h,020h,020h,0f0h,020h,020h,0c0h,0c0h	; 97b7     .  ..
	defb 0c2h,0c0h,0c0h,030h,023h,023h,020h,0c2h	; 97bf  ...0## .
	defb 020h,020h,020h,0f0h,030h,030h,030h,020h	; 97c7     .000 
	defb 0c0h,0c0h,020h,020h,020h,020h,020h,020h	; 97cf  ..      
	defb 0c2h,0c0h,090h,098h,060h,098h,060h,090h	; 97d7  ....`.`.
	defb 0f0h,070h,070h,050h,050h,050h,040h,040h	; 97df  .ppPPP@@
	defb 060h,020h,020h,020h,020h,020h,020h,020h	; 97e7  `       
	defb 0f0h,0f0h,070h,070h,070h,070h,050h,040h	; 97ef  ..ppppP@
	defb 020h,020h,020h,020h,020h,020h,0f0h,020h	; 97f7        . 
	defb 020h,020h,020h,020h,020h,020h,0f0h,020h	; 97ff        . 

; ----------------------------------------------------------------------
; DATOS dibujo_9807: El contrario: el de la clase 0, en pie; tambien golpeado
;   0x9807..0x9933  (300 bytes)
DATA_dibujo_9807:
	defb 000h,0c0h,0ffh,000h,000h,000h	; 9807
	defb 000h,0ffh,0ffh,030h,0ffh,000h	; 980d
	defb 020h,0ffh,0ffh,0ffh,070h,000h	; 9813
	defb 070h,0ffh,0ffh,020h,0ffh,000h	; 9819
	defb 000h,020h,020h,020h,020h,000h	; 981f
	defb 000h,020h,0ffh,000h,000h,000h	; 9825
	defb 000h,000h,000h,000h,000h,003h,007h,006h	; 982b  ........
	defb 000h,000h,000h,000h,0f0h,0fch,006h,072h	; 9833  .......r
	defb 007h,007h,003h,000h,06fh,0dfh,0bfh,0bfh	; 983b  ....o...
	defb 006h,0feh,0fch,0f8h,007h,0ffh,0c0h,0f8h	; 9843  ........
	defb 000h,000h,000h,000h,000h,0a0h,0d0h,0d0h	; 984b  ........
	defb 020h,04ch,090h,0a0h,0a0h,0a0h,000h,060h	; 9853   L.....`
	defb 001h,001h,001h,001h,003h,003h,003h,006h	; 985b  ........
	defb 0bfh,0bfh,0dfh,0e0h,0cfh,080h,007h,000h	; 9863  ........
	defb 0feh,0e0h,007h,0f8h,0fch,000h,0f8h,000h	; 986b  ........
	defb 0d8h,0d8h,084h,01ch,01ah,03ah,076h,076h	; 9873  .....:vv
	defb 060h,060h,0e0h,0c0h,080h,080h,000h,000h	; 987b  ``......
	defb 001h,007h,007h,007h,003h,003h,003h,001h	; 9883  ........
	defb 003h,000h,003h,007h,007h,007h,0a7h,093h	; 988b  ........
	defb 07fh,07dh,09bh,0d7h,0d7h,0d7h,0d8h,0e0h	; 9893  .}......
	defb 0f6h,0e6h,0e6h,0c3h,0c3h,083h,000h,001h	; 989b  ........
	defb 000h,000h,000h,020h,020h,060h,0c0h,0c0h	; 98a3  ...  `..
	defb 051h,050h,050h,090h,090h,020h,000h,000h	; 98ab  QPP.. ..
	defb 0e0h,0e0h,0f0h,070h,000h,070h,060h,0e0h	; 98b3  ...p.p`.
	defb 001h,000h,000h,000h,000h,000h,000h,000h	; 98bb  ........
	defb 080h,000h,000h,000h,000h,000h,000h,000h	; 98c3  ........
	defb 000h,000h,001h,001h,002h,003h,003h,003h	; 98cb  ........
	defb 0c0h,0c0h,080h,080h,000h,000h,0e0h,0e0h	; 98d3  ........
	defb 020h,020h,020h,020h,0f0h,030h,030h,0f0h	; 98db      .00.
	defb 0c0h,0c0h,0c0h,020h,030h,020h,020h,020h	; 98e3  ... 0   
	defb 020h,020h,020h,0c0h,0f0h,030h,023h,023h	; 98eb     ..0##
	defb 020h,020h,020h,020h,020h,020h,020h,0f0h	; 98f3         .
	defb 0c0h,0c0h,0c0h,020h,080h,020h,080h,020h	; 98fb  ... . . 
	defb 023h,0c2h,020h,090h,092h,020h,092h,020h	; 9903  #. .. . 
	defb 030h,030h,020h,020h,020h,020h,020h,020h	; 990b  00      
	defb 080h,020h,020h,020h,020h,020h,020h,020h	; 9913  .       
	defb 098h,020h,020h,020h,020h,020h,020h,020h	; 991b  .       
	defb 020h,020h,020h,0f0h,0f0h,0f0h,0f0h,020h	; 9923     .... 
	defb 020h,020h,020h,020h,020h,020h,0f0h,020h	; 992b        . 

; ----------------------------------------------------------------------
; DATOS dibujo_9933: El contrario: el de la clase 0, pegando
;   0x9933..0x9a5f  (300 bytes)
DATA_dibujo_9933:
	defb 000h,0ffh,0ffh,000h,0ffh,0ffh	; 9933
	defb 000h,0ffh,0ffh,0ffh,0ffh,020h	; 9939
	defb 000h,0ffh,0ffh,0ffh,020h,000h	; 993f
	defb 000h,0ffh,020h,020h,000h,000h	; 9945
	defb 000h,020h,020h,000h,000h,000h	; 994b
	defb 000h,020h,0ffh,000h,000h,000h	; 9951
	defb 000h,000h,000h,007h,01fh,030h,023h,070h	; 9957  .....0#p
	defb 000h,000h,000h,080h,0c0h,0e0h,060h,0e0h	; 995f  ......`.
	defb 030h,008h,0c8h,024h,014h,010h,00ch,01ch	; 9967  0..$....
	defb 000h,000h,000h,003h,003h,003h,003h,007h	; 996f  ........
	defb 07fh,07fh,03fh,000h,03fh,07fh,07fh,07fh	; 9977  ..?.?...
	defb 0e0h,0cfh,03fh,0ffh,0fch,0feh,0ffh,0f8h	; 997f  ..?.....
	defb 0e0h,070h,0bch,0bfh,08fh,080h,000h,0c0h	; 9987  .p......
	defb 038h,070h,0e0h,040h,001h,003h,007h,00eh	; 998f  8p.@....
	defb 017h,038h,070h,0e0h,0c0h,080h,000h,000h	; 9997  .8p.....
	defb 07fh,0bfh,0c0h,0f0h,0f0h,0e0h,0c0h,000h	; 999f  ........
	defb 0c7h,03eh,0e3h,09eh,003h,03fh,033h,02dh	; 99a7  .>...?3-
	defb 080h,060h,003h,0efh,0efh,0efh,0eeh,0ech	; 99af  .`......
	defb 034h,0f8h,0f0h,0e0h,080h,000h,000h,000h	; 99b7  4.......
	defb 0c0h,0c0h,0e0h,070h,030h,018h,018h,000h	; 99bf  ...p0...
	defb 01eh,01eh,01eh,01eh,01ch,03ch,038h,038h	; 99c7  .....<88
	defb 0e0h,0c0h,080h,000h,000h,000h,000h,000h	; 99cf  ........
	defb 014h,014h,0e4h,008h,070h,000h,000h,000h	; 99d7  ....p...
	defb 030h,030h,000h,030h,070h,060h,0e0h,0c0h	; 99df  00.0p`..
	defb 000h,001h,001h,001h,002h,003h,003h,003h	; 99e7  ........
	defb 0c0h,080h,080h,080h,000h,000h,0e0h,0e0h	; 99ef  ........
	defb 020h,020h,020h,0f0h,030h,020h,0f0h,0c0h	; 99f7     .0 ..
	defb 020h,020h,020h,0f0h,030h,030h,020h,020h	; 99ff     .00  
	defb 020h,020h,020h,020h,020h,020h,0f0h,070h	; 9a07        .p
	defb 020h,020h,020h,0f0h,020h,020h,020h,020h	; 9a0f     .    
	defb 0c0h,0c0h,0c0h,020h,020h,020h,0c0h,0c0h	; 9a17  ...   ..
	defb 020h,030h,030h,030h,023h,023h,020h,0c0h	; 9a1f   000## .
	defb 0f0h,030h,030h,030h,030h,020h,020h,090h	; 9a27  .0000  .
	defb 050h,050h,040h,040h,020h,020h,020h,020h	; 9a2f  PP@@    
	defb 0c0h,0c0h,020h,020h,020h,020h,020h,020h	; 9a37  ..      
	defb 080h,090h,080h,060h,020h,020h,020h,020h	; 9a3f  ...`    
	defb 080h,090h,020h,020h,020h,020h,020h,020h	; 9a47  ..      
	defb 0f0h,070h,070h,070h,050h,050h,040h,020h	; 9a4f  .pppPP@ 
	defb 020h,020h,020h,020h,020h,020h,0f0h,020h	; 9a57        . 

; ----------------------------------------------------------------------
; DATOS dibujo_9A5F: El contrario: el de la clase 3, en pie; tambien golpeado
;   0x9a5f..0x9b9b  (316 bytes)
DATA_dibujo_9A5F:
	defb 000h,0ffh,0a0h,0f0h,000h,000h	; 9a5f
	defb 0a0h,0ffh,0ffh,0ffh,000h,000h	; 9a65
	defb 0ffh,0a0h,0a0h,0ffh,000h,000h	; 9a6b
	defb 0ffh,0a0h,0a0h,0ffh,000h,000h	; 9a71
	defb 000h,0ffh,0ffh,0ffh,000h,000h	; 9a77
	defb 000h,0ffh,0ffh,0ffh,000h,000h	; 9a7d
	defb 000h,000h,000h,000h,001h,003h,007h,030h	; 9a83  .......0
	defb 000h,000h,038h,0fch,0feh,0c0h,001h,0f3h	; 9a8b  ..8.....
	defb 000h,000h,000h,000h,000h,000h,000h,03ch	; 9a93  .......<
	defb 000h,000h,000h,000h,000h,001h,003h,007h	; 9a9b  ........
	defb 0feh,0ffh,0ffh,07fh,03fh,0c7h,0e4h,08bh	; 9aa3  ....?...
	defb 073h,0e0h,0f7h,0fbh,0fbh,0fbh,0f7h,000h	; 9aab  s.......
	defb 03eh,0feh,0feh,0fch,0f8h,0e0h,01ch,00ch	; 9ab3  >.......
	defb 007h,00fh,00eh,01eh,03fh,07fh,07fh,0ffh	; 9abb  ....?...
	defb 004h,003h,004h,007h,00fh,01fh,03fh,03fh	; 9ac3  ......??
	defb 0feh,000h,0fch,002h,0feh,0ffh,0ffh,0ffh	; 9acb  ........
	defb 00eh,006h,006h,008h,01fh,01fh,01fh,03fh	; 9ad3  .......?
	defb 0ffh,0ffh,0ffh,000h,078h,038h,01ch,000h	; 9adb  ....x8..
	defb 03ch,001h,007h,00fh,00fh,00fh,00fh,00fh	; 9ae3  <.......
	defb 03eh,05dh,0cbh,0d7h,0efh,0efh,0e7h,0c7h	; 9aeb  >]......
	defb 03fh,03fh,0c0h,0ceh,0e6h,0f2h,0f4h,0f0h	; 9af3  ??......
	defb 00fh,007h,007h,007h,00fh,00fh,007h,007h	; 9afb  ........
	defb 0c3h,0c1h,080h,080h,0c0h,0c0h,080h,0c0h	; 9b03  ........
	defb 0f8h,0f8h,0f8h,038h,07eh,0feh,0fch,07ch	; 9b0b  ...8~..|
	defb 00fh,00fh,00fh,01fh,01fh,03eh,001h,00fh	; 9b13  .....>..
	defb 0c0h,0e1h,0e1h,0e3h,0f3h,037h,0e0h,0f1h	; 9b1b  .....7..
	defb 0fch,0feh,0feh,0feh,0feh,0f0h,03eh,0ffh	; 9b23  ......>.
	defb 0f0h,0f0h,0f0h,0f0h,0a0h,0a0h,0a0h,0f0h	; 9b2b  ........
	defb 0f0h,070h,050h,050h,050h,050h,0a0h,0a0h	; 9b33  .pPPPP..
	defb 0a0h,050h,050h,050h,050h,050h,050h,050h	; 9b3b  .PPPPPPP
	defb 0f0h,070h,050h,050h,050h,050h,0a0h,0a0h	; 9b43  .pPPPP..
	defb 0a0h,0a0h,0a0h,0f0h,050h,050h,050h,050h	; 9b4b  ....PPPP
	defb 0a0h,0a0h,0a0h,0f0h,070h,050h,050h,050h	; 9b53  ....pPPP
	defb 050h,050h,050h,060h,0a0h,0a0h,0a0h,0a0h	; 9b5b  PPP`....
	defb 050h,050h,0a0h,0a0h,0a0h,0a0h,0a0h,0a0h	; 9b63  PP......
	defb 0a0h,0a0h,0a0h,0a0h,050h,050h,050h,050h	; 9b6b  ....PPPP
	defb 0a0h,0a0h,0a0h,0a0h,050h,050h,050h,050h	; 9b73  ....PPPP
	defb 0a0h,0a0h,0a0h,0a0h,050h,050h,050h,050h	; 9b7b  ....PPPP
	defb 050h,050h,050h,050h,050h,050h,0a0h,0a0h	; 9b83  PPPPPP..
	defb 050h,050h,050h,050h,050h,050h,0a0h,0a0h	; 9b8b  PPPPPP..
	defb 050h,050h,050h,050h,050h,050h,0a0h,0a0h	; 9b93  PPPPPP..

; ----------------------------------------------------------------------
; DATOS dibujo_9B9B: El contrario: el de la clase 3, pegando
;   0x9b9b..0x9c87  (236 bytes)
DATA_dibujo_9B9B:
	defb 000h,000h,0a0h,0f0h,050h,000h	; 9b9b
	defb 000h,0ffh,0ffh,0ffh,050h,0a0h	; 9ba1
	defb 000h,0a0h,0a0h,000h,000h,000h	; 9ba7
	defb 000h,0a0h,0a0h,0a0h,000h,000h	; 9bad
	defb 000h,0ffh,0a0h,0ffh,000h,000h	; 9bb3
	defb 000h,0ffh,000h,0ffh,000h,000h	; 9bb9
	defb 000h,000h,038h,07ch,0feh,0f8h,0ffh,0feh	; 9bbf  ..8|....
	defb 000h,000h,000h,000h,000h,000h,000h,0e0h	; 9bc7  ........
	defb 000h,000h,000h,000h,000h,000h,000h,003h	; 9bcf  ........
	defb 00fh,01fh,01fh,00fh,007h,001h,006h,00dh	; 9bd7  ........
	defb 0ffh,0dfh,0bfh,0bfh,0bfh,0bch,0b0h,000h	; 9bdf  ........
	defb 0f0h,0e8h,0c8h,07fh,0ffh,07fh,0feh,060h	; 9be7  .......`
	defb 00fh,01fh,03fh,07fh,07fh,07fh,060h,000h	; 9bef  ..?...`.
	defb 07ch,07eh,07eh,07eh,03eh,01ch,000h,000h	; 9bf7  |~~~>...
	defb 00eh,00dh,00ch,005h,006h,003h,007h,007h	; 9bff  ........
	defb 0aah,054h,0aah,052h,0beh,0ffh,07fh,0ffh	; 9c07  .T.R....
	defb 00eh,00fh,006h,003h,000h,007h,007h,007h	; 9c0f  ........
	defb 0f8h,0f7h,0cfh,09fh,04fh,0efh,0f7h,0f3h	; 9c17  ....O...
	defb 000h,000h,0c0h,0c0h,0e0h,0f0h,0f0h,0f8h	; 9c1f  ........
	defb 007h,007h,00fh,00fh,00fh,01eh,03fh,03fh	; 9c27  ......??
	defb 0f1h,0e0h,0c0h,080h,000h,000h,000h,000h	; 9c2f  ........
	defb 0f8h,0fch,07ch,01ch,01fh,03fh,03eh,01fh	; 9c37  ..|..?>.
	defb 07eh,07eh,0feh,0ffh,0ffh,0f8h,01ch,0ffh	; 9c3f  ~~......
	defb 03fh,07fh,07fh,07fh,0ffh,0fch,00eh,07fh	; 9c47  ?.......
	defb 0f0h,050h,050h,050h,050h,050h,050h,050h	; 9c4f  .PPPPPPP
	defb 0f0h,050h,050h,050h,050h,050h,050h,050h	; 9c57  .PPPPPPP
	defb 0f0h,070h,050h,0a0h,0a0h,0a0h,0a0h,0a0h	; 9c5f  .pP.....
	defb 0a0h,0a0h,0a0h,0a0h,0c0h,070h,050h,050h	; 9c67  .....pPP
	defb 0a0h,0a0h,0a0h,0a0h,070h,050h,050h,050h	; 9c6f  ....pPPP
	defb 050h,050h,050h,050h,050h,050h,0a0h,0a0h	; 9c77  PPPPPP..
	defb 050h,050h,050h,050h,050h,050h,0a0h,0a0h	; 9c7f  PPPPPP..

; ----------------------------------------------------------------------
; DATOS dibujo_9C87: El contrario: el de la clase 2, en el suelo
;   0x9c87..0x9db3  (300 bytes)
DATA_dibujo_9C87:
	defb 000h,000h,0ffh,0ffh,000h,000h	; 9c87
	defb 000h,000h,0ffh,0ffh,080h,000h	; 9c8d
	defb 000h,0ffh,0ffh,0ffh,0ffh,000h	; 9c93
	defb 000h,0ffh,0ffh,0ffh,0ffh,000h	; 9c99
	defb 000h,000h,0ffh,0ffh,000h,000h	; 9c9f
	defb 000h,000h,0ffh,0ffh,000h,000h	; 9ca5
	defb 000h,000h,00ch,01fh,033h,039h,03fh,018h	; 9cab  ....39?.
	defb 000h,000h,070h,0f8h,08ch,03ch,0fch,038h	; 9cb3  ..p..<.8
	defb 00eh,00ch,007h,038h,07eh,07eh,03eh,04ch	; 9cbb  ...8~~>L
	defb 0e0h,070h,0e0h,03eh,0ffh,0ffh,0feh,038h	; 9cc3  .p.>...8
	defb 000h,000h,000h,000h,000h,000h,080h,0c0h	; 9ccb  ........
	defb 000h,000h,000h,003h,00fh,01fh,03fh,00fh	; 9cd3  ......?.
	defb 073h,0f7h,0e4h,0c3h,087h,087h,007h,00dh	; 9cdb  s.......
	defb 084h,0fch,03ch,0f0h,0f8h,0f8h,0f0h,0b8h	; 9ce3  ..<.....
	defb 0e0h,0f0h,070h,030h,030h,078h,078h,0fch	; 9ceb  ..p00xx.
	defb 018h,01ch,01ch,000h,000h,000h,000h,000h	; 9cf3  ........
	defb 00dh,00dh,00dh,01dh,01eh,01eh,03eh,03eh	; 9cfb  ......>>
	defb 0b8h,0b8h,0bch,0bch,03ch,03ch,01eh,01eh	; 9d03  ....<<..
	defb 0cch,038h,038h,018h,000h,000h,000h,000h	; 9d0b  .88.....
	defb 01ch,038h,038h,030h,018h,03ch,03ch,01ch	; 9d13  .880.<<.
	defb 01ah,00ch,01eh,01ch,006h,00eh,00eh,00eh	; 9d1b  ........
	defb 01ch,01ch,01ch,00eh,00fh,01ch,03eh,0feh	; 9d23  ......>.
	defb 00fh,007h,007h,007h,003h,006h,01fh,03fh	; 9d2b  .......?
	defb 080h,080h,0f0h,070h,050h,050h,040h,040h	; 9d33  ...pPP@@
	defb 080h,080h,0f0h,070h,050h,050h,040h,040h	; 9d3b  ...pPP@@
	defb 090h,080h,080h,0f0h,070h,050h,050h,040h	; 9d43  ....pPP@
	defb 090h,080h,080h,0f0h,070h,050h,050h,040h	; 9d4b  ....pPP@
	defb 080h,080h,080h,0f0h,070h,050h,050h,040h	; 9d53  ....pPP@
	defb 090h,080h,080h,060h,0f0h,070h,050h,0f0h	; 9d5b  ...`.pP.
	defb 0f0h,090h,080h,060h,0f0h,070h,050h,0f0h	; 9d63  ...`.pP.
	defb 080h,080h,080h,0f0h,070h,050h,050h,040h	; 9d6b  ....pPP@
	defb 090h,080h,060h,0f0h,0f0h,0f0h,0f0h,0f0h	; 9d73  ..`.....
	defb 090h,080h,080h,080h,080h,080h,080h,080h	; 9d7b  ........
	defb 090h,080h,080h,080h,080h,080h,080h,080h	; 9d83  ........
	defb 040h,090h,080h,060h,080h,080h,080h,080h	; 9d8b  @..`....
	defb 060h,0f0h,070h,050h,0f0h,090h,090h,080h	; 9d93  `.pP....
	defb 060h,0f0h,070h,050h,0f0h,090h,090h,080h	; 9d9b  `.pP....
	defb 080h,080h,080h,080h,060h,0f0h,070h,050h	; 9da3  ....`.pP
	defb 080h,080h,080h,080h,060h,0f0h,070h,050h	; 9dab  ....`.pP

; ----------------------------------------------------------------------
; DATOS dibujo_9DB3: El contrario: el de la clase 2, en el aire; tambien
;   golpeado
;   0x9db3..0x9eb7  (260 bytes)
DATA_dibujo_9DB3:
	defb 000h,000h,000h,000h,000h,000h	; 9db3
	defb 000h,000h,000h,000h,000h,000h	; 9db9
	defb 000h,000h,000h,0ffh,0ffh,000h	; 9dbf
	defb 000h,000h,0ffh,0ffh,0ffh,000h	; 9dc5
	defb 000h,0ffh,0ffh,0ffh,0ffh,000h	; 9dcb
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,000h	; 9dd1
	defb 000h,000h,000h,060h,0f8h,0fch,07eh,03ch	; 9dd7  ...`..~<
	defb 078h,0deh,0dfh,0f3h,01eh,0f0h,098h,0f0h	; 9ddf  x.......
	defb 000h,001h,006h,01fh,03fh,00fh,03ch,01ch	; 9de7  ....?.<.
	defb 0f3h,0eeh,00eh,007h,009h,01eh,01bh,038h	; 9def  .......8
	defb 078h,0feh,0ffh,07eh,0f1h,067h,083h,0c1h	; 9df7  x..~.g..
	defb 000h,000h,000h,000h,001h,007h,00fh,07eh	; 9dff  .......~
	defb 004h,000h,003h,01fh,07fh,0ffh,0ffh,0f8h	; 9e07  ........
	defb 07fh,03fh,0ddh,0dbh,0bbh,0b7h,003h,003h	; 9e0f  .?......
	defb 087h,0cfh,09fh,033h,08ch,0ceh,0c4h,0c0h	; 9e17  ...3....
	defb 007h,0fch,03fh,00eh,000h,000h,000h,000h	; 9e1f  ..?.....
	defb 0ffh,0fch,000h,000h,000h,000h,000h,000h	; 9e27  ........
	defb 000h,000h,001h,00eh,01eh,038h,030h,060h	; 9e2f  .....80`
	defb 001h,01ch,0fdh,0feh,0ffh,000h,000h,000h	; 9e37  ........
	defb 0e0h,060h,080h,0e0h,060h,000h,000h,000h	; 9e3f  .`..`...
	defb 080h,080h,080h,0f0h,070h,050h,050h,040h	; 9e47  ....pPP@
	defb 0f0h,070h,050h,050h,050h,080h,080h,080h	; 9e4f  .pPPP...
	defb 080h,080h,0f0h,070h,050h,050h,080h,080h	; 9e57  ...pPP..
	defb 090h,080h,080h,090h,080h,080h,060h,0f0h	; 9e5f  ......`.
	defb 0f0h,070h,050h,050h,090h,080h,080h,060h	; 9e67  .pPP...`
	defb 080h,080h,080h,080h,0f0h,070h,050h,090h	; 9e6f  .....pP.
	defb 080h,080h,0f0h,090h,080h,080h,080h,060h	; 9e77  .......`
	defb 070h,050h,0f0h,090h,080h,080h,080h,080h	; 9e7f  pP......
	defb 0f0h,070h,050h,040h,090h,080h,080h,080h	; 9e87  .pP@....
	defb 080h,070h,050h,040h,080h,080h,080h,080h	; 9e8f  .pP@....
	defb 080h,060h,080h,080h,080h,080h,080h,080h	; 9e97  .`......
	defb 080h,080h,080h,0f0h,070h,050h,050h,040h	; 9e9f  ....pPP@
	defb 060h,0f0h,090h,080h,060h,080h,080h,080h	; 9ea7  `...`...
	defb 080h,060h,0f0h,070h,050h,080h,080h,080h	; 9eaf  .`.pP...

; ----------------------------------------------------------------------
; DATOS dibujo_9EB7: El contrario: el de la clase 1, golpe bajo
;   0x9eb7..0xa03b  (388 bytes)
DATA_dibujo_9EB7:
	defb 000h,000h,0ffh,0ffh,000h,000h	; 9eb7
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,000h	; 9ebd
	defb 050h,0ffh,0ffh,0ffh,0ffh,0ffh	; 9ec3
	defb 040h,0ffh,0ffh,0ffh,000h,000h	; 9ec9
	defb 000h,0ffh,0ffh,0ffh,000h,000h	; 9ecf
	defb 000h,0ffh,0ffh,0ffh,000h,000h	; 9ed5
	defb 000h,000h,01fh,070h,0e3h,0e7h,0e7h,0f0h	; 9edb  ...p....
	defb 000h,000h,000h,0c0h,060h,0a0h,0a0h,060h	; 9ee3  ....`..`
	defb 07fh,00fh,001h,000h,000h,001h,001h,003h	; 9eeb  ........
	defb 0feh,0ffh,0ffh,01fh,0f8h,0fdh,0fdh,0fdh	; 9ef3  ........
	defb 01fh,0e0h,0ffh,0e0h,01fh,0ffh,0ffh,0e0h	; 9efb  ........
	defb 03fh,0ffh,0ffh,0fch,006h,0efh,0efh,0efh	; 9f03  ?.......
	defb 0feh,0f0h,080h,000h,000h,000h,000h,080h	; 9f0b  ........
	defb 003h,003h,001h,003h,003h,002h,001h,007h	; 9f13  ........
	defb 0fah,0f7h,0c0h,07fh,0f9h,0fdh,0fdh,0fdh	; 9f1b  ........
	defb 03fh,0ffh,043h,01ch,05eh,05eh,07eh,07eh	; 9f23  ?.C.^^~~
	defb 00fh,0efh,0e6h,0c1h,0dfh,001h,0c0h,0c0h	; 9f2b  ........
	defb 0b8h,07fh,0f3h,0fbh,0f7h,0f6h,01eh,000h	; 9f33  ........
	defb 000h,000h,078h,07ch,0feh,0deh,01eh,01ch	; 9f3b  ..x|....
	defb 03fh,000h,000h,000h,000h,000h,000h,000h	; 9f43  ?.......
	defb 0ffh,000h,01fh,03fh,03fh,03fh,03fh,01fh	; 9f4b  ...????.
	defb 07ch,003h,0d7h,0d7h,0efh,0efh,0e3h,0e5h	; 9f53  |.......
	defb 000h,0c0h,0e0h,0f0h,0f0h,0f8h,0f8h,0fch	; 9f5b  ........
	defb 01fh,00fh,004h,00fh,00fh,00fh,00fh,007h	; 9f63  ........
	defb 0e2h,0c3h,081h,0c0h,0c0h,0c0h,0c0h,080h	; 9f6b  ........
	defb 0fch,07ch,09ch,063h,07eh,0fch,0fch,0f8h	; 9f73  .|.c~...
	defb 007h,00fh,00fh,01fh,01ch,03bh,037h,02fh	; 9f7b  .....;7/
	defb 080h,0c1h,0c1h,0e3h,0e3h,076h,0b6h,0d4h	; 9f83  .....v..
	defb 0e0h,0c0h,0b0h,078h,078h,0e4h,09eh,07fh	; 9f8b  ...xx...
	defb 050h,050h,0f0h,090h,090h,080h,060h,060h	; 9f93  PP....``
	defb 050h,050h,050h,090h,090h,080h,080h,080h	; 9f9b  PPP.....
	defb 0f0h,030h,020h,050h,050h,050h,050h,050h	; 9fa3  .0 PPPPP
	defb 0f0h,030h,020h,0c0h,070h,050h,050h,050h	; 9fab  .0 .pPPP
	defb 060h,020h,020h,0c0h,070h,050h,050h,040h	; 9fb3  `  .pPP@
	defb 0f0h,030h,020h,0c0h,070h,050h,050h,050h	; 9fbb  .0 .pPPP
	defb 0f0h,030h,020h,050h,050h,050h,050h,050h	; 9fc3  .0 PPPPP
	defb 050h,050h,050h,070h,050h,050h,050h,050h	; 9fcb  PPPpPPPP
	defb 070h,050h,050h,090h,080h,080h,080h,060h	; 9fd3  pPP....`
	defb 050h,050h,050h,050h,050h,050h,040h,050h	; 9fdb  PPPPPP@P
	defb 070h,070h,050h,050h,050h,050h,040h,040h	; 9fe3  ppPPPP@@
	defb 0f0h,0f0h,0f0h,090h,090h,080h,080h,060h	; 9feb  .......`
	defb 040h,0c0h,0f0h,050h,050h,050h,050h,050h	; 9ff3  @..PPPPP
	defb 060h,0f0h,0f0h,050h,050h,050h,050h,050h	; 9ffb  `..PPPPP
	defb 050h,0f0h,050h,050h,050h,050h,050h,050h	; a003  P.PPPPPP
	defb 050h,050h,050h,040h,040h,040h,040h,040h	; a00b  PPP@@@@@
	defb 050h,050h,050h,040h,040h,040h,040h,040h	; a013  PPP@@@@@
	defb 050h,050h,040h,050h,040h,040h,040h,040h	; a01b  PP@P@@@@
	defb 040h,090h,090h,080h,080h,080h,060h,060h	; a023  @.....``
	defb 040h,090h,090h,080h,080h,080h,060h,060h	; a02b  @.....``
	defb 040h,040h,090h,090h,080h,080h,060h,060h	; a033  @@....``

; ----------------------------------------------------------------------
; DATOS dibujo_A03B: El contrario: el de la clase 1, golpe alto
;   0xa03b..0xa1af  (372 bytes)
DATA_dibujo_A03B:
	defb 000h,000h,0ffh,0ffh,000h,0ffh	; a03b
	defb 000h,0ffh,0ffh,0ffh,0ffh,0ffh	; a041
	defb 000h,0ffh,0ffh,0ffh,000h,000h	; a047
	defb 000h,0ffh,0ffh,050h,000h,000h	; a04d
	defb 040h,0ffh,0ffh,0ffh,000h,000h	; a053
	defb 0ffh,0ffh,000h,0ffh,0ffh,000h	; a059
	defb 000h,000h,000h,007h,01fh,03fh,03fh,07fh	; a05f  .....??.
	defb 000h,000h,000h,080h,0e0h,010h,048h,068h	; a067  ......Hh
	defb 000h,000h,000h,000h,000h,000h,00eh,03fh	; a06f  .......?
	defb 000h,01fh,007h,001h,006h,006h,00dh,00dh	; a077  ........
	defb 07fh,0ffh,0ffh,0ffh,078h,0f7h,0f7h,0f7h	; a07f  ....x...
	defb 088h,0ffh,0f8h,01fh,0ffh,0ffh,0fch,0f3h	; a087  ........
	defb 007h,079h,0bdh,0bdh,0bdh,07fh,0ffh,0f8h	; a08f  .y......
	defb 07fh,07fh,07fh,06fh,04eh,000h,000h,000h	; a097  ...oN...
	defb 01dh,02ch,030h,02dh,01dh,03ch,0fdh,003h	; a09f  .,0-.<..
	defb 0fbh,01ch,0e7h,0f3h,0feh,007h,0f8h,0ffh	; a0a7  ........
	defb 0c7h,030h,0f0h,0e0h,000h,080h,000h,0c0h	; a0af  .0......
	defb 003h,004h,007h,007h,00fh,00fh,00fh,00eh	; a0b7  ........
	defb 003h,0fdh,0feh,0feh,0f0h,00eh,07dh,0fbh	; a0bf  ......}.
	defb 0a0h,0a0h,060h,0c0h,0b0h,0b8h,0b8h,0bch	; a0c7  ..`.....
	defb 000h,000h,000h,000h,000h,000h,001h,003h	; a0cf  ........
	defb 00eh,00eh,000h,03fh,07fh,0ffh,0feh,0f8h	; a0d7  ...?....
	defb 0f1h,0e1h,0c0h,000h,0c0h,080h,000h,000h	; a0df  ........
	defb 0bch,0deh,0deh,060h,03fh,07eh,07ch,0f8h	; a0e7  ...`?~|.
	defb 007h,007h,00eh,01dh,01bh,037h,02eh,029h	; a0ef  .....7.)
	defb 0e0h,000h,0c0h,0e0h,0e0h,090h,078h,0fch	; a0f7  ......x.
	defb 0f8h,0f8h,0f6h,0efh,0dfh,0dch,0b3h,08fh	; a0ff  ........
	defb 000h,000h,000h,000h,000h,080h,0c0h,0e0h	; a107  ........
	defb 050h,050h,050h,0f0h,090h,080h,080h,060h	; a10f  PPP....`
	defb 050h,050h,050h,0f0h,090h,080h,080h,060h	; a117  PPP....`
	defb 0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,090h	; a11f  ........
	defb 0f0h,0f0h,030h,020h,050h,050h,050h,050h	; a127  ..0 PPPP
	defb 060h,0f0h,030h,020h,0c0h,070h,050h,050h	; a12f  `.0 .pPP
	defb 060h,0f0h,030h,050h,050h,050h,050h,050h	; a137  `.0PPPPP
	defb 0f0h,070h,050h,050h,050h,050h,040h,040h	; a13f  .pPPPP@@
	defb 090h,080h,080h,060h,060h,0f0h,0f0h,0f0h	; a147  ...``...
	defb 050h,050h,050h,050h,050h,050h,040h,070h	; a14f  PPPPPP@p
	defb 050h,050h,050h,050h,040h,040h,0f0h,070h	; a157  PPPP@@.p
	defb 040h,050h,050h,040h,050h,040h,050h,070h	; a15f  @PP@P@Pp
	defb 070h,050h,050h,050h,050h,050h,050h,050h	; a167  pPPPPPPP
	defb 070h,0f0h,050h,050h,050h,050h,050h,050h	; a16f  p.PPPPPP
	defb 050h,050h,040h,050h,040h,040h,040h,040h	; a177  PP@P@@@@
	defb 050h,050h,050h,050h,040h,040h,050h,050h	; a17f  PPPP@@PP
	defb 050h,050h,050h,050h,050h,040h,040h,040h	; a187  PPPPP@@@
	defb 040h,090h,090h,080h,080h,080h,060h,060h	; a18f  @.....``
	defb 040h,090h,090h,080h,080h,080h,060h,060h	; a197  @.....``
	defb 040h,090h,090h,080h,080h,080h,060h,060h	; a19f  @.....``
	defb 040h,040h,040h,040h,040h,080h,080h,060h	; a1a7  @@@@@..`

; ----------------------------------------------------------------------
; DATOS dibujo_A1AF: El contrario: el de la clase 1, golpeado
;   0xa1af..0xa303  (340 bytes)
DATA_dibujo_A1AF:
	defb 000h,000h,000h,000h,000h,000h	; a1af
	defb 000h,0ffh,0ffh,000h,000h,000h	; a1b5
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,000h	; a1bb
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,000h	; a1c1
	defb 000h,0ffh,0ffh,0ffh,040h,090h	; a1c7
	defb 000h,000h,000h,0ffh,0ffh,0ffh	; a1cd
	defb 000h,000h,000h,003h,007h,007h,007h,007h	; a1d3  ........
	defb 000h,000h,0f8h,0feh,083h,019h,019h,083h	; a1db  ........
	defb 0ffh,01fh,003h,000h,001h,003h,003h,003h	; a1e3  ........
	defb 0f8h,0ffh,0ffh,03fh,0f0h,0fdh,0fah,0f7h	; a1eb  ...?....
	defb 07ch,001h,0ffh,001h,0feh,0e1h,03eh,0ffh	; a1f3  |.....>.
	defb 0ffh,0ffh,0fch,0e0h,000h,0e0h,040h,0dfh	; a1fb  ......@.
	defb 0f0h,080h,000h,000h,000h,000h,000h,000h	; a203  ........
	defb 001h,003h,003h,002h,001h,007h,03fh,000h	; a20b  ......?.
	defb 0c0h,07fh,0f9h,0fdh,0fdh,0fdh,0ffh,000h	; a213  ........
	defb 041h,03eh,03eh,00eh,07eh,07eh,07eh,000h	; a21b  A>>.~~~.
	defb 0ddh,0bdh,0bdh,0bdh,03fh,0c0h,000h,0f8h	; a223  ....?...
	defb 07ch,07ch,07ch,07ch,07ch,01ch,000h,000h	; a22b  |||||...
	defb 01dh,01dh,01eh,00eh,00fh,007h,001h,000h	; a233  ........
	defb 0f9h,0feh,0ffh,0ffh,00fh,0f0h,0ffh,03fh	; a23b  .......?
	defb 0ffh,03fh,0cfh,0f7h,0c8h,039h,0b8h,07ch	; a243  .?...9.|
	defb 000h,0d0h,0b0h,078h,0f8h,0f8h,0fdh,0fdh	; a24b  ...x....
	defb 000h,000h,000h,000h,000h,000h,0f0h,0efh	; a253  ........
	defb 0fch,078h,0f6h,0efh,0dfh,0deh,0b9h,0a7h	; a25b  .x......
	defb 06dh,01dh,01dh,00eh,086h,042h,0e1h,0f0h	; a263  m....B..
	defb 0eeh,0dch,0d8h,0b0h,0a0h,040h,000h,000h	; a26b  .....@..
	defb 080h,090h,080h,080h,080h,080h,060h,060h	; a273  ......``
	defb 0f0h,090h,0f0h,090h,090h,080h,060h,060h	; a27b  ......``
	defb 0f0h,030h,020h,050h,050h,050h,050h,050h	; a283  .0 PPPPP
	defb 0f0h,030h,020h,0c0h,070h,050h,050h,050h	; a28b  .0 .pPPP
	defb 060h,030h,020h,0c0h,070h,040h,070h,050h	; a293  `0 .p@pP
	defb 0f0h,030h,020h,0c0h,050h,050h,050h,070h	; a29b  .0 .PPPp
	defb 0f0h,030h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; a2a3  .0......
	defb 050h,050h,050h,050h,050h,040h,040h,050h	; a2ab  PPPPP@@P
	defb 050h,0f0h,070h,050h,050h,040h,040h,050h	; a2b3  P.pPP@@P
	defb 050h,090h,090h,080h,080h,060h,060h,050h	; a2bb  P....``P
	defb 050h,050h,050h,050h,040h,070h,050h,0f0h	; a2c3  PPPP@pP.
	defb 090h,090h,080h,080h,060h,060h,050h,050h	; a2cb  ....``PP
	defb 0f0h,050h,050h,050h,050h,050h,050h,050h	; a2d3  .PPPPPPP
	defb 0f0h,050h,050h,050h,050h,050h,050h,050h	; a2db  .PPPPPPP
	defb 050h,050h,050h,050h,050h,040h,040h,040h	; a2e3  PPPPP@@@
	defb 040h,090h,090h,080h,080h,080h,060h,060h	; a2eb  @.....``
	defb 040h,090h,080h,080h,080h,080h,060h,060h	; a2f3  @.....``
	defb 080h,080h,080h,080h,060h,060h,040h,040h	; a2fb  ....``@@

; ----------------------------------------------------------------------
; DATOS pasos_repetidos: Los mismos dos punteros que la tabla que sigue; no
;   los lee nadie
;   0xa303..0xa307  (4 bytes)
DATA_pasos_repetidos:
	defw 08b73h,08a87h	; a303  -> DATA_dibujo_8B73 DATA_dibujo_8A87

; ----------------------------------------------------------------------
; DATOS dibujos_de_andar
;   0xa307..0xa30b  (4 bytes)
DATA_dibujos_de_andar:
	defw 08b73h,08a87h	; a307  -> DATA_dibujo_8B73 DATA_dibujo_8A87

; ----------------------------------------------------------------------
; DATOS giros_hacia_atras: Los sprites del salto hacia atras
;   0xa30b..0xa313  (8 bytes)
DATA_giros_hacia_atras:
	defw 0004ch,0005ch,0006ch,0003ch	; a30b

; ----------------------------------------------------------------------
; DATOS giros_hacia_delante: Los mismos, en el orden contrario
;   0xa313..0xa31b  (8 bytes)
DATA_giros_hacia_delante:
	defw 0003ch,0006ch,0005ch,0004ch	; a313

; ----------------------------------------------------------------------
; DATOS dibujos_golpe_con_boton
;   0xa31b..0xa31f  (4 bytes)
DATA_dibujos_golpe_con_boton:
	defw 08e3fh,08f13h	; a31b  -> DATA_dibujo_8E3F DATA_dibujo_8F13

; ----------------------------------------------------------------------
; DATOS dibujos_golpe: Armando, bajo y alto; el cuarto no existe
;   0xa31f..0xa327  (8 bytes)
DATA_dibujos_golpe:
	defw 08b73h,08ff7h,090d3h,00000h	; a31f  -> DATA_dibujo_8B73 DATA_dibujo_8FF7 DATA_dibujo_90D3 0x0000

; ----------------------------------------------------------------------
; DATOS dibujos_patada
;   0xa327..0xa32b  (4 bytes)
DATA_dibujos_patada:
	defw 08c8fh,08d53h	; a327  -> DATA_dibujo_8C8F DATA_dibujo_8D53

; ----------------------------------------------------------------------
; DATOS dibujos_golpeado: De cara, vencido de cara, por la espalda y vencido
;   de espaldas
;   0xa32b..0xa333  (8 bytes)
DATA_dibujos_golpeado:
	defw 0947bh,09567h,095d3h,0968fh	; a32b  -> DATA_dibujo_947B DATA_dibujo_9567 DATA_dibujo_95D3 DATA_dibujo_968F

; ----------------------------------------------------------------------
; DATOS dibujos_clase_0: Mirando a la izquierda (en espejo, en memoria) y a la
;   derecha
;   0xa333..0xa33f  (12 bytes)
DATA_dibujos_clase_0:
	defw 0ecafh,0eb1fh,0ee3fh	; a333
	defw 096fbh,09807h,09933h	; a339  -> DATA_dibujo_96FB DATA_dibujo_9807 DATA_dibujo_9933

; ----------------------------------------------------------------------
; DATOS dibujos_clase_1
;   0xa33f..0xa347  (8 bytes)
DATA_dibujos_clase_1:
	defw 0ecafh,0ee3fh	; a33f
	defw 09eb7h,0a03bh	; a343  -> DATA_dibujo_9EB7 DATA_dibujo_A03B

; ----------------------------------------------------------------------
; DATOS dibujos_clase_2
;   0xa347..0xa34f  (8 bytes)
DATA_dibujos_clase_2:
	defw 09c87h,09db3h	; a347  -> DATA_dibujo_9C87 DATA_dibujo_9DB3
	defw 0ecafh,0eb1fh	; a34b

; ----------------------------------------------------------------------
; DATOS dibujos_clase_3
;   0xa34f..0xa357  (8 bytes)
DATA_dibujos_clase_3:
	defw 0eb1fh,0ecafh	; a34f
	defw 09a5fh,09b9bh	; a353  -> DATA_dibujo_9A5F DATA_dibujo_9B9B

; ----------------------------------------------------------------------
; DATOS dibujos_despedido: Por lado y clase
;   0xa357..0xa367  (16 bytes)
DATA_dibujos_despedido:
	defw 0eb1fh,0eb1fh,0eb1fh,0eb1fh	; a357
	defw 09807h,0a1afh,09db3h,09a5fh	; a35f  -> DATA_dibujo_9807 DATA_dibujo_A1AF DATA_dibujo_9DB3 DATA_dibujo_9A5F

; ----------------------------------------------------------------------
; DATOS sitios_del_espejo: Donde quedan en espejo los tres dibujos del
;   contrario
;   0xa367..0xa36d  (6 bytes)
DATA_sitios_del_espejo:
	defw 0eb1fh,0ecafh,0ee3fh	; a367

; ----------------------------------------------------------------------
; DATOS dibujos_por_clase: Los que hay que poner en espejo para cada clase; un
;   0 copia 400 bytes de la BIOS que nadie mira. Para la clase 4 lee mas alla
;   de la tabla
;   0xa36d..0xa385  (24 bytes)
DATA_dibujos_por_clase:
	defw 09807h,096fbh,09933h	; a36d  -> DATA_dibujo_9807 DATA_dibujo_96FB DATA_dibujo_9933
	defw 0a1afh,09eb7h,0a03bh	; a373  -> DATA_dibujo_A1AF DATA_dibujo_9EB7 DATA_dibujo_A03B
	defw 09db3h,09c87h,00000h	; a379  -> DATA_dibujo_9DB3 DATA_dibujo_9C87 0x0000
	defw 09a5fh,09b9bh,00000h	; a37f  -> DATA_dibujo_9A5F DATA_dibujo_9B9B 0x0000

; ======================================================================
; CODIGO 0xa385..0xa3b8  (51 bytes)
; ======================================================================


prepara_espejos:		; Los dibujos del contrario mirando a la izquierda: tres por clase
	xor a			;a385
un_espejo:
	cp 003h		;a386   ; tres
	ret nc			;a388   ; ya estan los tres
	ld l,a			;a389
	ld h,000h		;a38a
	add hl,hl			;a38c   ; dos bytes por direccion
	ld bc,0a367h		;a38d   ; donde ira
	add hl,bc			;a390
	ld e,(hl)			;a391
	inc hl			;a392
	ld d,(hl)			;a393
	push de			;a394
	ld l,a			;a395
	ld h,000h		;a396
	add hl,hl			;a398
	ex de,hl			;a399
	ld hl,0e3b3h		;a39a   ; la clase de contrario
	ld l,(hl)			;a39d
	ld h,000h		;a39e
	add hl,hl			;a3a0
	ld c,l			;a3a1
	ld b,h			;a3a2
	add hl,hl			;a3a3   ; seis bytes por clase
	add hl,bc			;a3a4
	ld bc,0a36dh		;a3a5   ; los de su clase
	add hl,bc			;a3a8   ; cual de los tres
	add hl,de			;a3a9
	ld e,(hl)			;a3aa
	inc hl			;a3ab
	ld d,(hl)			;a3ac
	ex de,hl			;a3ad
	pop de			;a3ae
	push af			;a3af
	call espejo_de_dibujo		;a3b0   ; en espejo, a la memoria
	pop af			;a3b3
	inc a			;a3b4
	jp un_espejo		;a3b5   ; y otra vuelta

; ----------------------------------------------------------------------
; DATOS caracteres_del_pasillo: Catorce caracteres, del 4 al 17: vigas, juntas
;   y suelo
;   0xa3b8..0xa428  (112 bytes)
DATA_caracteres_del_pasillo:
	defb 0ffh,0ffh,000h,0ffh,08ah,0ffh,000h,0ffh	; a3b8  ........
	defb 0ffh,0ffh,07ch,0ffh,08ah,0ffh,07ch,0ffh	; a3c0  ..|...|.
	defb 000h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; a3c8  ........
	defb 000h,066h,066h,018h,03ch,018h,066h,066h	; a3d0  .ff.<.ff
	defb 0ffh,000h,0ffh,08ah,0ffh,000h,0ffh,0ffh	; a3d8  ........
	defb 0ffh,07ch,0ffh,08ah,0ffh,07ch,0ffh,0ffh	; a3e0  .|...|..
	defb 000h,040h,00ah,000h,030h,004h,004h,020h	; a3e8  .@..0.. 
	defb 000h,066h,066h,066h,066h,066h,066h,066h	; a3f0  .fffffff
	defb 010h,001h,010h,001h,010h,001h,010h,001h	; a3f8  ........
	defb 030h,003h,030h,003h,030h,003h,030h,003h	; a400  0.0.0.0.
	defb 070h,007h,070h,007h,070h,007h,070h,007h	; a408  p.p.p.p.
	defb 0f0h,00fh,0f0h,00fh,0f0h,00fh,0f0h,00fh	; a410  ........
	defb 0f1h,01fh,0f1h,01fh,0f1h,01fh,0f1h,01fh	; a418  ........
	defb 0f3h,03fh,0f3h,03fh,0f3h,03fh,0f3h,03fh	; a420  .?.?.?.?

; ----------------------------------------------------------------------
; DATOS colores_del_pasillo: Los de los ocho primeros
;   0xa428..0xa468  (64 bytes)
DATA_colores_del_pasillo:
	defb 0f1h,051h,081h,051h,0f1h,051h,081h,051h	; a428  .Q.Q.Q.Q
	defb 0f1h,051h,081h,051h,0f1h,051h,081h,051h	; a430  .Q.Q.Q.Q
	defb 051h,041h,051h,071h,0f1h,071h,051h,041h	; a438  QAQq.qQA
	defb 051h,041h,051h,081h,081h,081h,051h,041h	; a440  QAQ...QA
	defb 051h,081h,051h,0f1h,051h,081h,051h,0f1h	; a448  Q.Q.Q.Q.
	defb 051h,081h,051h,0f1h,051h,081h,051h,0f1h	; a450  Q.Q.Q.Q.
	defb 041h,081h,021h,041h,051h,081h,081h,0a1h	; a458  A.!AQ...
	defb 041h,071h,051h,041h,041h,041h,041h,041h	; a460  AqQAAAAA

; ----------------------------------------------------------------------
; DATOS rotulo: El rotulo de la portada: 98 caracteres
;   0xa468..0xa778  (784 bytes)
DATA_rotulo:
	defb 000h,000h,000h,001h,003h,003h,003h,007h	; a468  ........
	defb 007h,01fh,07fh,0ffh,0ffh,0ffh,0ffh,0ffh	; a470  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; a478  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; a480  ........
	defb 000h,000h,080h,080h,0c0h,0c0h,0e0h,0e0h	; a488  ........
	defb 03fh,03fh,03fh,07fh,07fh,07fh,0ffh,0ffh	; a490  ???.....
	defb 0fch,0fah,0fah,0f9h,0f1h,0f0h,0f0h,0e0h	; a498  ........
	defb 000h,000h,000h,000h,000h,080h,080h,040h	; a4a0  .......@
	defb 007h,007h,00fh,00fh,00fh,01fh,01fh,01fh	; a4a8  ........
	defb 0ffh,0ffh,0ffh,0ffh,0feh,0fch,0fch,0fch	; a4b0  ........
	defb 0ffh,0ffh,0c0h,000h,000h,000h,000h,000h	; a4b8  ........
	defb 0ffh,0ffh,0ffh,0ffh,07fh,07fh,03fh,03fh	; a4c0  ......??
	defb 0f0h,0f1h,0fbh,0ffh,0ffh,0ffh,0ffh,0ffh	; a4c8  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0feh,0fch	; a4d0  ........
	defb 0e0h,0e0h,0c0h,0c0h,080h,001h,001h,001h	; a4d8  ........
	defb 040h,020h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; a4e0  @ ......
	defb 000h,000h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; a4e8  ........
	defb 000h,000h,000h,080h,080h,0c0h,0c1h,0e1h	; a4f0  ........
	defb 000h,000h,01fh,03fh,07fh,0ffh,0ffh,0ffh	; a4f8  ...?....
	defb 000h,000h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; a500  ........
	defb 000h,000h,000h,080h,0c0h,0e0h,0f0h,0f8h	; a508  ........
	defb 000h,000h,000h,01fh,01fh,03fh,03fh,03fh	; a510  .....???
	defb 000h,000h,000h,0fch,0fah,0f1h,0f1h,0f1h	; a518  ........
	defb 000h,000h,000h,0ffh,0ffh,0ffh,0ffh,0ffh	; a520  ........
	defb 000h,000h,000h,0ffh,0ffh,0ffh,0ffh,0ffh	; a528  ........
	defb 000h,000h,000h,000h,080h,0c0h,0e0h,0f0h	; a530  ........
	defb 03fh,03fh,03fh,07fh,07fh,07fh,0ffh,0ffh	; a538  ???.....
	defb 0f8h,0f8h,0f8h,0f0h,0f0h,0f0h,0e0h,0e0h	; a540  ........
	defb 007h,008h,010h,010h,020h,020h,020h,040h	; a548  ....   @
	defb 0dfh,01fh,00fh,00fh,00fh,01fh,03fh,07fh	; a550  ......?.
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; a558  ........
	defb 0f8h,0f0h,0e0h,0c0h,080h,000h,000h,080h	; a560  ........
	defb 003h,003h,003h,007h,007h,007h,00fh,00fh	; a568  ........
	defb 0ffh,0ffh,0f8h,0f8h,0f0h,0ffh,0ffh,0ffh	; a570  ........
	defb 0ffh,0ffh,07fh,07fh,0ffh,0ffh,0ffh,0ffh	; a578  ........
	defb 0e3h,0f3h,0f3h,0f7h,0f7h,0f7h,0efh,0efh	; a580  ........
	defb 0ffh,0ffh,0feh,0feh,0feh,0fch,0fch,0fch	; a588  ........
	defb 0ffh,0ffh,007h,007h,007h,00fh,00fh,00fh	; a590  ........
	defb 0fch,0feh,0fdh,0f8h,0f8h,0f8h,0f1h,0f1h	; a598  ........
	defb 07fh,07fh,07fh,0ffh,0ffh,0ffh,0ffh,0ffh	; a5a0  ........
	defb 0e3h,0e3h,0e3h,0c7h,0c7h,0c7h,08fh,08fh	; a5a8  ........
	defb 0ffh,0ffh,0ffh,0f8h,0f8h,0f0h,0f0h,0f0h	; a5b0  ........
	defb 0ffh,0ffh,0ffh,01fh,01fh,03fh,03fh,03fh	; a5b8  .....???
	defb 0f0h,0e8h,0e8h,0e4h,0c4h,0c2h,0c2h,081h	; a5c0  ........
	defb 0ffh,07fh,07fh,03fh,03fh,01fh,01fh,00fh	; a5c8  ...??...
	defb 0e0h,0e0h,0f0h,0f0h,0f8h,0ffh,0ffh,0ffh	; a5d0  ........
	defb 040h,041h,083h,087h,08fh,0ffh,0ffh,0ffh	; a5d8  @A......
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; a5e0  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; a5e8  ........
	defb 080h,0c0h,0c0h,0e0h,0e0h,0fch,0fch,0f8h	; a5f0  ........
	defb 00fh,01fh,01fh,01fh,03fh,03fh,03fh,07fh	; a5f8  ....???.
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0cfh	; a600  ........
	defb 0ffh,0ffh,0ffh,0feh,0f8h,0f0h,0f8h,0ffh	; a608  ........
	defb 0efh,0dfh,09fh,01fh,03fh,03fh,03fh,07fh	; a610  ....???.
	defb 0f8h,0f8h,0f8h,0f0h,0f0h,0f0h,0e0h,0e0h	; a618  ........
	defb 01fh,01fh,01fh,03fh,03fh,03fh,07fh,07fh	; a620  ...???..
	defb 0f1h,0e3h,0e3h,0e3h,0c7h,0c7h,0c7h,08fh	; a628  ........
	defb 0ffh,0ffh,0ffh,0ffh,0feh,0feh,0feh,0fch	; a630  ........
	defb 08fh,01fh,01fh,01fh,03fh,03fh,03fh,07fh	; a638  ....???.
	defb 0e0h,0e0h,0e0h,0c0h,0c0h,0c0h,081h,081h	; a640  ........
	defb 07fh,07fh,07fh,0ffh,0ffh,0feh,0feh,0feh	; a648  ........
	defb 081h,081h,002h,002h,002h,004h,004h,004h	; a650  ........
	defb 00fh,007h,007h,003h,003h,001h,001h,000h	; a658  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; a660  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; a668  ........
	defb 0ffh,0ffh,0feh,0fch,0f8h,0f0h,0e0h,0c0h	; a670  ........
	defb 0ffh,07fh,07fh,03fh,03fh,01fh,01fh,00fh	; a678  ...??...
	defb 0f8h,0f8h,0f0h,0f0h,0f0h,0e1h,0e1h,0e1h	; a680  ........
	defb 07fh,07fh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; a688  ........
	defb 0cfh,0cfh,087h,087h,087h,003h,003h,003h	; a690  ........
	defb 0ffh,0ffh,0feh,0feh,0feh,0fch,0fch,0fch	; a698  ........
	defb 07fh,07fh,03fh,03fh,01fh,01fh,00fh,00fh	; a6a0  ..??....
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; a6a8  ........
	defb 0ffh,0ffh,0ffh,0ffh,0feh,0fch,0f8h,0f0h	; a6b0  ........
	defb 08fh,08fh,01fh,01fh,01fh,03fh,03fh,03fh	; a6b8  .....???
	defb 0fch,0fch,0f8h,0f8h,0f8h,0f1h,0f1h,0f1h	; a6c0  ........
	defb 07fh,07fh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; a6c8  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; a6d0  ........
	defb 0fch,0fch,0f8h,0f0h,0e0h,0c0h,080h,000h	; a6d8  ........
	defb 008h,008h,008h,010h,010h,010h,020h,020h	; a6e0  ......  
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; a6e8  ........
	defb 080h,040h,040h,020h,020h,010h,010h,00fh	; a6f0  .@@  ...
	defb 000h,000h,000h,000h,000h,000h,000h,0ffh	; a6f8  ........
	defb 000h,000h,000h,000h,000h,000h,001h,0feh	; a700  ........
	defb 008h,004h,01ch,024h,044h,082h,002h,001h	; a708  ...$D...
	defb 000h,000h,000h,000h,000h,000h,000h,0ffh	; a710  ........
	defb 000h,000h,000h,000h,000h,000h,000h,0ffh	; a718  ........
	defb 004h,004h,005h,009h,009h,008h,010h,0f0h	; a720  ........
	defb 000h,000h,000h,000h,000h,080h,080h,0ffh	; a728  ........
	defb 004h,014h,012h,022h,021h,041h,040h,080h	; a730  ..."!A@.
	defb 000h,000h,000h,000h,000h,000h,080h,0ffh	; a738  ........
	defb 000h,000h,000h,000h,000h,000h,000h,0ffh	; a740  ........
	defb 010h,010h,008h,008h,014h,024h,042h,083h	; a748  .....$B.
	defb 000h,000h,000h,000h,000h,000h,001h,0ffh	; a750  ........
	defb 080h,080h,040h,040h,0a0h,0a0h,010h,01fh	; a758  ..@@....
	defb 000h,000h,000h,000h,000h,000h,000h,0ffh	; a760  ........
	defb 000h,000h,000h,000h,001h,002h,004h,0f8h	; a768  ........
	defb 020h,040h,040h,080h,000h,000h,000h,000h	; a770   @@.....

; ----------------------------------------------------------------------
; DATOS sprite_explosion_grande: La explosion y el chispazo, grandes
;   0xa778..0xa798  (32 bytes)
DATA_sprite_explosion_grande:
	defb 001h,003h,00fh,06fh,007h,07fh,0ffh,037h,0bfh,07fh,01dh,01fh,063h,03fh,007h,006h	; a778  ...o...7....c?..
	defb 080h,0d8h,030h,0ech,0ech,0feh,0fch,0ffh,0ffh,0f8h,0ffh,0fch,0f6h,0b8h,0ech,030h	; a788  ..0............0

; ----------------------------------------------------------------------
; DATOS sprite_explosion_chica: Lo mismo, pequeno
;   0xa798..0xa7b8  (32 bytes)
DATA_sprite_explosion_chica:
	defb 000h,008h,004h,012h,048h,024h,051h,014h,08ah,021h,008h,04ah,020h,005h,000h,002h	; a798  ....H$Q..!.J ...
	defb 080h,040h,080h,028h,084h,050h,022h,048h,0a5h,028h,042h,020h,048h,040h,0a0h,000h	; a7a8  .@.(.P"H.(B H@..

; ----------------------------------------------------------------------
; DATOS sprite_capsula_vida: La capsula de la vida
;   0xa7b8..0xa7d8  (32 bytes)
DATA_sprite_capsula_vida:
	defb 000h,00fh,000h,07fh,000h,076h,0f6h,076h,076h,076h,077h,073h,000h,07fh,000h,00fh	; a7b8  .....v.vvvws....
	defb 000h,0f0h,000h,0feh,000h,0deh,0dfh,0dbh,0dfh,0deh,0d8h,098h,000h,0feh,000h,0f0h	; a7c8  ................

; ----------------------------------------------------------------------
; DATOS sprite_capsula_bomba: La capsula de la bomba
;   0xa7d8..0xa7f8  (32 bytes)
DATA_sprite_capsula_bomba:
	defb 010h,018h,00ch,00eh,00dh,003h,0ffh,03fh,00fh,017h,03bh,07bh,0c3h,003h,002h,002h	; a7d8  .......?..;{....
	defb 040h,040h,0c0h,0c3h,0deh,0dch,0e8h,0f0h,0fch,0ffh,0c0h,0b0h,070h,030h,018h,008h	; a7e8  @@..........p0..

; ----------------------------------------------------------------------
; DATOS sprite_bola: La bola del final
;   0xa7f8..0xa818  (32 bytes)
DATA_sprite_bola:
	defb 007h,01fh,03fh,07fh,07ch,0f3h,0c6h,08dh,08dh,0c6h,0f3h,07ch,07fh,03fh,01fh,007h	; a7f8  ..?.|......|.?..
	defb 0e0h,0f8h,0fch,0feh,03eh,0cfh,063h,0b1h,0b1h,063h,0cfh,03eh,0feh,0fch,0f8h,0e0h	; a808  ....>.c..c.>....

; ----------------------------------------------------------------------
; DATOS sprite_disparo_2: El segundo dibujo de disparo enemigo
;   0xa818..0xa838  (32 bytes)
DATA_sprite_disparo_2:
	defb 000h,000h,000h,000h,000h,000h,00dh,03bh,00dh,000h,000h,000h,000h,000h,000h,000h	; a818  .......;........
	defb 000h,000h,000h,000h,000h,000h,0b0h,0dch,0b0h,000h,000h,000h,000h,000h,000h,000h	; a828  ................

; ----------------------------------------------------------------------
; DATOS sprite_disparo_3: El tercero
;   0xa838..0xa858  (32 bytes)
DATA_sprite_disparo_3:
	defb 000h,000h,001h,001h,003h,002h,001h,003h,003h,001h,002h,003h,001h,001h,000h,000h	; a838  ................
	defb 000h,000h,000h,000h,080h,080h,000h,080h,080h,000h,080h,080h,000h,000h,000h,000h	; a848  ................

; ----------------------------------------------------------------------
; DATOS caracteres_de_la_bomba: Cuatro caracteres y sus colores
;   0xa858..0xa898  (64 bytes)
DATA_caracteres_de_la_bomba:
	defb 007h,01fh,03fh,07fh,0f8h,03fh,0f8h,045h	; a858  ..?..?.E
	defb 0e0h,0f8h,0fch,0feh,01fh,0fch,01fh,042h	; a860  .......B
	defb 045h,0f8h,01fh,0f8h,07fh,07fh,03fh,007h	; a868  E.....?.
	defb 042h,01fh,0f8h,01fh,0fch,0fch,0f8h,0e0h	; a870  B.......
	defb 091h,090h,080h,080h,06fh,0f6h,0f0h,0a0h	; a878  ....o...
	defb 0f0h,090h,090h,080h,08fh,0f8h,0f0h,0a0h	; a880  ........
	defb 0a0h,0f0h,0f8h,08fh,060h,060h,060h,060h	; a888  ....````
	defb 0a0h,0f0h,0f8h,08fh,080h,060h,060h,060h	; a890  .....```

; ----------------------------------------------------------------------
; DATOS caracter_del_estallido
;   0xa898..0xa8a0  (8 bytes)
DATA_caracter_del_estallido:
	defb 02ah,0b4h,07dh,0aeh,07fh,0b4h,02fh,054h	; a898  *.}.../T

; ----------------------------------------------------------------------
; DATOS sprite_disparo_1: El primer dibujo de disparo enemigo
;   0xa8a0..0xa8c0  (32 bytes)
DATA_sprite_disparo_1:
	defb 060h,0f0h,0b0h,060h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; a8a0  `..`............
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; a8b0  ................

; ----------------------------------------------------------------------
; DATOS caracteres_del_rayo_ancho: Doce caracteres; los demas trozos salen de
;   darles la vuelta. Los cuatro ultimos son los de los rayos auxiliares
;   0xa8c0..0xa920  (96 bytes)
DATA_caracteres_del_rayo_ancho:
	defb 001h,002h,004h,008h,010h,020h,040h,080h	; a8c0  ..... @.
	defb 000h,000h,000h,000h,003h,00ch,030h,0c0h	; a8c8  ......0.
	defb 003h,00ch,030h,0c0h,000h,000h,000h,000h	; a8d0  ..0.....
	defb 000h,000h,000h,000h,000h,000h,00fh,0f0h	; a8d8  ........
	defb 000h,000h,000h,000h,00fh,0f0h,000h,000h	; a8e0  ........
	defb 000h,000h,00fh,0f0h,000h,000h,000h,000h	; a8e8  ........
	defb 00fh,0f0h,000h,000h,000h,000h,000h,000h	; a8f0  ........
	defb 000h,000h,000h,000h,000h,000h,000h,0ffh	; a8f8  ........
	defb 000h,000h,081h,0c3h,07eh,03ch,000h,000h	; a900  ....~<..
	defb 000h,040h,040h,060h,070h,038h,01eh,000h	; a908  .@@`p8..
	defb 00ch,018h,030h,030h,030h,030h,018h,00ch	; a910  ..0000..
	defb 000h,01eh,038h,070h,060h,040h,040h,000h	; a918  ..8p`@@.

; ----------------------------------------------------------------------
; DATOS sprites_enemigos: Veintinueve sprites: del 12 al 40
;   0xa920..0xacc0  (928 bytes)
DATA_sprites_enemigos:
	defb 000h,000h,000h,071h,011h,03bh,00bh,03fh,00bh,07bh,011h,071h,000h,000h,000h,000h	; a920  ...q.;.?.{.q....
	defb 01ch,078h,0f0h,0f0h,0f8h,081h,052h,05bh,052h,081h,0f8h,0f0h,0f0h,078h,01ch,000h	; a930  .x....R[R....x..
	defb 000h,000h,000h,000h,000h,031h,013h,03eh,015h,073h,001h,000h,000h,000h,000h,000h	; a940  .....1.>.s......
	defb 000h,000h,000h,01eh,0f8h,0f0h,082h,0abh,0f2h,0f9h,0f0h,078h,01ch,000h,000h,000h	; a950  ...........x....
	defb 000h,000h,000h,000h,000h,000h,000h,031h,01fh,033h,000h,000h,000h,000h,000h,000h	; a960  .......1.3......
	defb 000h,000h,000h,000h,000h,000h,001h,052h,0d5h,0f8h,07fh,000h,000h,000h,000h,000h	; a970  .......R........
	defb 007h,01eh,03fh,07fh,07fh,0bfh,0bfh,0bfh,09fh,04fh,047h,021h,018h,007h,000h,000h	; a980  ..?......OG!....
	defb 080h,060h,0b0h,0f8h,0c8h,0ech,0ech,0fch,0fch,0f8h,0f8h,0f0h,060h,080h,000h,000h	; a990  .`..........`...
	defb 007h,01fh,038h,073h,064h,0e8h,0e8h,0a8h,0a4h,073h,058h,02fh,018h,007h,000h,000h	; a9a0  ..8sd....sX/....
	defb 080h,0e0h,030h,098h,048h,02ch,02ch,02ch,04ch,098h,038h,0f0h,0e0h,080h,000h,000h	; a9b0  ..0.H,,,L.8.....
	defb 000h,000h,000h,000h,007h,01eh,003h,0ffh,003h,018h,006h,000h,000h,000h,000h,000h	; a9c0  ................
	defb 000h,003h,03fh,0feh,0feh,045h,0bbh,0bbh,083h,001h,000h,0f8h,03eh,003h,000h,000h	; a9d0  ..?..E......>...
	defb 018h,01eh,01ch,01ch,01ch,039h,03bh,032h,035h,025h,02eh,02eh,01dh,01bh,034h,020h	; a9e0  .....9;25%....4 
	defb 000h,040h,0c0h,0c0h,0e8h,038h,010h,0c8h,0dch,0beh,07eh,0f8h,0c0h,000h,000h,000h	; a9f0  .@...8....~.....
	defb 001h,006h,01eh,00eh,00eh,00eh,006h,006h,006h,002h,002h,002h,002h,000h,000h,000h	; aa00  ................
	defb 0a0h,0ech,0d8h,0d8h,0d0h,0a0h,0a0h,0a0h,0a0h,0c0h,0c0h,0c0h,080h,080h,080h,080h	; aa10  ................
	defb 002h,014h,034h,034h,036h,03bh,03ch,09fh,01fh,08fh,003h,0e0h,000h,07fh,000h,00fh	; aa20  ..446;<.........
	defb 080h,050h,058h,058h,0d8h,0b8h,078h,0f6h,0f4h,0eeh,098h,03eh,060h,0fch,000h,0e0h	; aa30  .PXX..x....>`...
	defb 003h,007h,00fh,00fh,00fh,007h,001h,006h,000h,009h,001h,015h,005h,035h,005h,00fh	; aa40  .............5..
	defb 0a0h,050h,048h,0a4h,0d8h,0e4h,0fch,0fch,038h,0e6h,000h,07ch,000h,038h,040h,0e0h	; aa50  .PH.....8..|.8@.
	defb 000h,000h,000h,000h,000h,000h,001h,00eh,0ffh,007h,000h,000h,000h,000h,000h,000h	; aa60  ................
	defb 000h,000h,000h,003h,01eh,06ch,0edh,00ch,0f9h,0fch,03eh,007h,000h,000h,000h,000h	; aa70  .....l....>.....
	defb 002h,007h,006h,006h,00fh,00fh,00fh,00fh,00eh,00eh,00ch,00ch,009h,008h,009h,000h	; aa80  ................
	defb 000h,000h,080h,040h,040h,040h,0c0h,000h,0c0h,080h,0c0h,000h,040h,080h,040h,080h	; aa90  ...@@@......@.@.
	defb 000h,000h,001h,003h,007h,00eh,01fh,03ch,061h,003h,00bh,015h,04ah,015h,008h,002h	; aaa0  .......<a...J...
	defb 000h,078h,0cch,08ah,019h,031h,0e3h,077h,0beh,0deh,05ch,0b8h,030h,060h,040h,000h	; aab0  .x...1.w..\.0`@.
	defb 00fh,007h,02bh,015h,028h,052h,027h,055h,0a5h,057h,02ah,054h,029h,013h,007h,00fh	; aac0  ..+.(R'U.W*T)...
	defb 0e0h,0f8h,0fch,086h,0c2h,0e1h,07fh,061h,061h,07fh,0e1h,0c2h,086h,0fch,0f8h,0e0h	; aad0  .......aa.......
	defb 001h,003h,006h,00eh,01ch,03dh,07dh,075h,0e6h,0c7h,08dh,0f8h,041h,023h,01eh,000h	; aae0  .....=}u....A#..
	defb 040h,010h,028h,052h,028h,0d0h,060h,080h,01ch,0f8h,0f0h,0e0h,0c0h,080h,000h,000h	; aaf0  @.(R(.`.........
	defb 000h,000h,000h,000h,000h,000h,000h,003h,000h,000h,000h,000h,000h,000h,000h,000h	; ab00  ................
	defb 000h,000h,000h,000h,000h,080h,080h,000h,080h,080h,000h,000h,000h,000h,000h,000h	; ab10  ................
	defb 000h,000h,000h,000h,000h,000h,000h,001h,001h,000h,000h,000h,000h,000h,000h,000h	; ab20  ................
	defb 000h,000h,000h,000h,000h,000h,000h,080h,080h,000h,000h,000h,000h,000h,000h,000h	; ab30  ................
	defb 000h,000h,000h,000h,000h,000h,000h,007h,000h,000h,000h,000h,000h,000h,000h,000h	; ab40  ................
	defb 000h,000h,000h,020h,020h,060h,080h,060h,080h,060h,020h,020h,000h,000h,000h,000h	; ab50  ...  `.`.`  ....
	defb 000h,000h,000h,000h,000h,000h,003h,03fh,007h,000h,000h,000h,000h,000h,000h,000h	; ab60  .......?........
	defb 000h,000h,000h,008h,018h,078h,0f0h,0f0h,0f0h,0e0h,060h,020h,000h,000h,000h,000h	; ab70  .....x....` ....
	defb 000h,000h,002h,00ah,01ah,01ah,01bh,05ch,00fh,043h,000h,010h,000h,00fh,000h,000h	; ab80  .......\.C......
	defb 000h,000h,080h,0a0h,0b0h,0b0h,0b0h,074h,0e8h,08ch,030h,078h,0c0h,0e0h,000h,000h	; ab90  .......t..0x....
	defb 000h,000h,000h,002h,006h,006h,006h,017h,003h,008h,001h,007h,000h,000h,000h,000h	; aba0  ................
	defb 000h,000h,000h,080h,0c0h,0c0h,0c0h,0d0h,080h,060h,080h,0c0h,000h,000h,000h,000h	; abb0  .........`......
	defb 000h,000h,000h,000h,000h,001h,001h,003h,003h,001h,000h,000h,000h,000h,000h,000h	; abc0  ................
	defb 000h,000h,000h,000h,000h,080h,080h,0c0h,0c0h,080h,000h,000h,000h,000h,000h,000h	; abd0  ................
	defb 001h,001h,021h,013h,01bh,00fh,007h,0ffh,01fh,007h,00dh,019h,021h,001h,001h,000h	; abe0  ..!.........!...
	defb 000h,000h,008h,030h,060h,0c0h,0f0h,0feh,0c0h,0e0h,0b0h,090h,008h,000h,000h,000h	; abf0  ...0`...........
	defb 003h,00eh,017h,023h,059h,064h,0f5h,09ah,0d9h,0f5h,06ch,051h,03bh,016h,00fh,003h	; ac00  ...#Yd....lQ;...
	defb 0c0h,070h,068h,0d4h,092h,026h,06fh,099h,05dh,08fh,046h,092h,0cch,068h,070h,0c0h	; ac10  .ph..&o.].F..hp.
	defb 003h,01ch,03dh,065h,074h,07dh,082h,0adh,092h,080h,07dh,065h,074h,03dh,01ch,003h	; ac20  ..=et}....}et=..
	defb 0c0h,038h,0bch,026h,0b6h,0beh,001h,0adh,0b5h,041h,0beh,026h,036h,0bch,038h,0c0h	; ac30  .8.&.....A.&6.8.
	defb 038h,07dh,0feh,0feh,0feh,07dh,03ah,007h,01fh,00fh,007h,000h,000h,000h,000h,000h	; ac40  8}...}:.........
	defb 0e0h,0f0h,0f8h,0f8h,0f8h,0f0h,0e0h,000h,0c0h,080h,000h,000h,000h,000h,000h,000h	; ac50  ................
	defb 007h,00fh,01fh,007h,03ah,07dh,0feh,0feh,0feh,07dh,038h,000h,000h,000h,000h,000h	; ac60  ....:}...}8.....
	defb 000h,080h,0c0h,000h,0e0h,0f0h,0f8h,0f8h,0f8h,0f0h,0e0h,000h,000h,000h,000h,000h	; ac70  ................
	defb 007h,00fh,00fh,000h,00fh,000h,01fh,000h,01fh,000h,00fh,000h,00fh,00fh,007h,000h	; ac80  ................
	defb 0c0h,0e0h,0e0h,000h,0e0h,000h,0f0h,000h,0f0h,000h,0e0h,000h,0e0h,0e0h,0c0h,000h	; ac90  ................
	defb 00fh,03fh,03fh,000h,07fh,000h,07fh,000h,03fh,03fh,00fh,000h,000h,000h,000h,000h	; aca0  .??.....??......
	defb 0e0h,0f8h,0f8h,000h,0fch,000h,0fch,000h,0f8h,0f8h,0e0h,000h,000h,000h,000h,000h	; acb0  ................

; ----------------------------------------------------------------------
; DATOS sprites_del_robot: Cinco sprites, del 1 al 5: cuerpo y piernas
;   0xacc0..0xad60  (160 bytes)
DATA_sprites_del_robot:
	defb 01eh,03fh,030h,032h,03ah,008h,0f5h,076h,0afh,0dfh,0dfh,0deh,0c0h,0bdh,07fh,03dh	; acc0  .?02:..v.......=
	defb 000h,000h,000h,000h,000h,000h,0c0h,000h,040h,040h,060h,0e0h,000h,070h,05bh,070h	; acd0  ........@@`..p[p
	defb 002h,03dh,03dh,01eh,00fh,00eh,005h,003h,007h,007h,007h,007h,007h,006h,005h,003h	; ace0  .==.............
	defb 000h,0c0h,0e0h,0f0h,070h,060h,040h,000h,000h,000h,040h,060h,000h,000h,080h,0e0h	; acf0  ....p`@...@`....
	defb 002h,03dh,03dh,01eh,00fh,00eh,005h,003h,007h,007h,007h,007h,007h,006h,005h,003h	; ad00  .==.............
	defb 000h,0c0h,0c0h,0e0h,060h,010h,070h,070h,078h,038h,038h,038h,030h,01eh,098h,0e0h	; ad10  ....`.ppx8880...
	defb 002h,01dh,01dh,01dh,01ch,01ch,010h,00ch,01ch,038h,038h,078h,0f0h,030h,0c0h,070h	; ad20  .........88x.0.p
	defb 000h,0c0h,0c0h,0e0h,0e0h,090h,070h,070h,038h,038h,038h,038h,030h,01eh,018h,000h	; ad30  ......pp88880...
	defb 002h,01dh,01dh,01dh,01ch,01ch,011h,00dh,01dh,039h,03bh,07bh,0f1h,036h,0c3h,071h	; ad40  .........9;{.6.q
	defb 000h,0c0h,0c0h,0c0h,0c0h,0c0h,040h,080h,080h,080h,080h,080h,080h,080h,000h,0c0h	; ad50  ......@.........

; ----------------------------------------------------------------------
; DATOS sprite_del_robot_0
;   0xad60..0xad80  (32 bytes)
DATA_sprite_del_robot_0:
	defb 01eh,03fh,030h,032h,03ah,008h,000h,000h,000h,000h,000h,000h,000h,03dh,07fh,03dh	; ad60  .?02:........=.=
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,070h,05bh,070h	; ad70  .............p[p

; ----------------------------------------------------------------------
; DATOS caracteres_del_canon: El disparo del canon: cuatro caracteres y sus
;   colores
;   0xad80..0xadc0  (64 bytes)
DATA_caracteres_del_canon:
	defb 000h,000h,036h,06dh,0dbh,0b6h,000h,000h	; ad80  ..6m....
	defb 000h,000h,0dbh,0b6h,06ch,0d8h,000h,000h	; ad88  ....l...
	defb 000h,0b6h,0dbh,06dh,036h,000h,000h,000h	; ad90  ...m6...
	defb 000h,0d8h,06ch,0b6h,0dbh,000h,000h,000h	; ad98  ..l.....
	defb 0f1h,0f1h,0f1h,071h,051h,041h,0f1h,0f1h	; ada0  ...qQA..
	defb 0f1h,0f1h,0f1h,071h,051h,041h,0f1h,0f1h	; ada8  ...qQA..
	defb 0f1h,0f1h,071h,051h,041h,0f1h,0f1h,0f1h	; adb0  ..qQA...
	defb 0f1h,0f1h,071h,051h,041h,0f1h,0f1h,0f1h	; adb8  ..qQA...

; ----------------------------------------------------------------------
; DATOS decorado_2: Un color por caracter (255, por filas), los 36 dibujos y
;   los colores por filas
;   0xadc0..0xaf34  (372 bytes)
DATA_decorado_2:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; adc0
	defb 0f6h,0f6h,0f6h,0f6h,0f6h,0f6h	; adc6
	defb 096h,096h,096h,096h,096h,096h	; adcc
	defb 0f6h,0f6h,0f6h,0f6h,0f6h,0f6h	; add2
	defb 0f6h,0f6h,0f6h,0f6h,0f6h,0f6h	; add8
	defb 0f6h,0f6h,0f6h,0f6h,0f6h,0f6h	; adde
	defb 000h,010h,03ah,0ffh,007h,0eeh,08dh,013h	; ade4  ..:.....
	defb 000h,000h,000h,000h,087h,09eh,0dah,0e4h	; adec  ........
	defb 000h,000h,008h,07ch,0f7h,0e6h,06bh,039h	; adf4  ...|..k9
	defb 000h,000h,000h,038h,0fch,0cch,06ah,020h	; adfc  ...8..j 
	defb 000h,004h,02eh,07eh,003h,0dbh,0d2h,0a1h	; ae04  ...~....
	defb 000h,000h,000h,000h,001h,0c7h,03bh,000h	; ae0c  ......;.
	defb 000h,007h,00fh,07fh,0ech,08ch,01ch,032h	; ae14  .......2
	defb 000h,000h,0c0h,0a0h,0d0h,06eh,0b3h,055h	; ae1c  .....n.U
	defb 000h,000h,000h,010h,038h,07fh,0aah,02ch	; ae24  ....8..,
	defb 000h,030h,038h,07ch,0aeh,057h,08ch,052h	; ae2c  .08|.W.R
	defb 000h,000h,000h,000h,0c0h,078h,0dfh,030h	; ae34  .....x.0
	defb 000h,000h,000h,000h,000h,007h,01ch,0cah	; ae3c  ........
	defb 077h,06eh,0cdh,04eh,094h,019h,095h,000h	; ae44  wn.N....
	defb 053h,032h,026h,054h,018h,03eh,07eh,000h	; ae4c  S2&T.>~.
	defb 06eh,066h,0e6h,0f4h,071h,0a2h,094h,000h	; ae54  nf..q...
	defb 0c6h,0e4h,071h,076h,046h,022h,049h,000h	; ae5c  ..qvF"I.
	defb 0b8h,09ch,04fh,067h,071h,099h,01bh,000h	; ae64  ..Ogq...
	defb 00ah,03bh,0e4h,017h,0c7h,0adh,000h,000h	; ae6c  .;......
	defb 000h,000h,000h,001h,002h,00eh,019h,094h	; ae74  ........
	defb 000h,038h,06eh,0cbh,052h,0c4h,09ah,01fh	; ae7c  .8n.R...
	defb 000h,000h,000h,000h,0c0h,060h,030h,098h	; ae84  .....`0.
	defb 000h,000h,000h,000h,000h,003h,006h,00fh	; ae8c  ........
	defb 000h,000h,000h,000h,0c0h,030h,098h,084h	; ae94  .....0..
	defb 000h,000h,008h,01ch,038h,06eh,0f2h,0abh	; ae9c  ....8n..
	defb 079h,051h,0d3h,0a7h,0c7h,0a7h,0aeh,050h	; aea4  yQ.....P
	defb 06fh,08bh,07dh,0e2h,03ch,0c4h,06ch,0fch	; aeac  o.}.<.l.
	defb 08ch,0fch,032h,0eeh,0edh,037h,01ah,08ch	; aeb4  ..2..7..
	defb 00eh,01ah,0b5h,07bh,08bh,011h,092h,064h	; aebc  ...{...d
	defb 0deh,0b2h,065h,02ah,09dh,092h,0c8h,04bh	; aec4  ..e*...K
	defb 0d2h,036h,08ah,0d5h,0e4h,072h,0ach,058h	; aecc  .6...r.X
	defb 059h,0deh,087h,073h,0d1h,0d9h,094h,000h	; aed4  Y..s....
	defb 064h,03eh,03ah,039h,018h,0beh,092h,000h	; aedc  d>:9....
	defb 0c5h,0f5h,054h,0a4h,059h,088h,06ah,000h	; aee4  ..T.Y.j.
	defb 010h,054h,0b6h,030h,030h,04ch,0f4h,000h	; aeec  .T.00L..
	defb 084h,09ah,098h,049h,0c7h,024h,018h,000h	; aef4  ...I.$..
	defb 06ch,0efh,067h,0d3h,028h,018h,028h,000h	; aefc  l.g.(.(.
	defb 0f1h,0f1h,0f1h,0f1h,0f9h,096h,096h,096h	; af04  ........
	defb 0f1h,0f1h,0f1h,0f1h,0f1h,096h,096h,096h	; af0c  ........
	defb 0f1h,0f1h,0f1h,0f1h,0f6h,096h,096h,096h	; af14  ........
	defb 0f1h,0f1h,091h,091h,091h,096h,096h,096h	; af1c  ........
	defb 0f1h,0f1h,0f1h,0f1h,0f9h,096h,096h,096h	; af24  ........
	defb 0f1h,0f1h,0f1h,0f1h,091h,091h,096h,096h	; af2c  ........

; ----------------------------------------------------------------------
; DATOS decorado_5: Un color para todo y los 36 dibujos
;   0xaf34..0xb055  (289 bytes)
DATA_decorado_5:
	defb 020h	; af34
	defb 001h,000h,083h,0f7h,0fah,03dh,0cch,060h	; af35  .....=.`
	defb 088h,068h,018h,0fbh,0f7h,0a3h,000h,000h	; af3d  .h......
	defb 020h,06ch,0e6h,0c6h,0d7h,0b7h,073h,0c0h	; af45   l....s.
	defb 062h,036h,00eh,0fdh,0fbh,0e7h,091h,018h	; af4d  b6......
	defb 004h,064h,01ch,0fbh,0f7h,08ah,030h,01ch	; af55  .d....0.
	defb 0c4h,060h,01fh,0ffh,0f5h,0eah,04eh,026h	; af5d  .`....N&
	defb 00ch,01ch,038h,038h,078h,078h,071h,08fh	; af65  ..88xxq.
	defb 000h,00eh,003h,019h,030h,070h,0e3h,04fh	; af6d  ....0p.O
	defb 002h,002h,0c3h,0e3h,0a7h,01fh,0feh,0fch	; af75  ........
	defb 043h,076h,02eh,01ch,03ch,03bh,06bh,073h	; af7d  Cv..<;ks
	defb 003h,019h,030h,070h,078h,067h,09fh,07fh	; af85  ..0pxg..
	defb 080h,0e0h,0f0h,078h,038h,07ch,03ch,05dh	; af8d  ...x8|<]
	defb 0fdh,0feh,069h,0b3h,043h,0f1h,0a8h,050h	; af95  ..i.C..P
	defb 0bfh,07eh,0fdh,0eah,0d4h,0a8h,054h,028h	; af9d  .~....T(
	defb 0f0h,086h,02fh,017h,02fh,015h,002h,001h	; afa5  .././...
	defb 0aah,059h,007h,0ffh,0ffh,0fbh,0ach,050h	; afad  .Y.....P
	defb 0fah,0e5h,0cah,0dch,09ch,068h,014h,008h	; afb5  .....h..
	defb 03dh,05ah,039h,058h,029h,059h,029h,014h	; afbd  =Z9X)Y).
	defb 000h,080h,0c0h,0f0h,0cfh,03fh,07fh,0fah	; afc5  .....?..
	defb 000h,000h,000h,0f0h,0fch,0feh,0ffh,0bfh	; afcd  ........
	defb 008h,00ch,00eh,007h,007h,00bh,01dh,0bdh	; afd5  ........
	defb 000h,03fh,0f4h,050h,0a0h,0c0h,0c7h,0dfh	; afdd  .?.P....
	defb 070h,03ch,01fh,01fh,007h,00bh,087h,0ebh	; afe5  p<......
	defb 001h,00dh,019h,0b8h,0b8h,0b0h,0b0h,0a0h	; afed  ........
	defb 0f5h,0aah,054h,00bh,09fh,0d4h,0cbh,0c7h	; aff5  ..T.....
	defb 05fh,0afh,017h,008h,007h,0ffh,0ffh,0fdh	; affd  _.......
	defb 0d3h,0e7h,09fh,07fh,0fah,0e9h,0d2h,04bh	; b005  .......K
	defb 0dfh,0b5h,0b8h,057h,027h,053h,028h,014h	; b00d  ...W'S(.
	defb 0e7h,06fh,08fh,01eh,0f8h,0e0h,008h,018h	; b015  .o......
	defb 041h,031h,07bh,07bh,0fch,05fh,0afh,017h	; b01d  A1{{._..
	defb 0cfh,09fh,0bdh,0beh,075h,06ah,075h,02ah	; b025  ....uju*
	defb 0f6h,0b8h,054h,0a8h,050h,0a0h,000h,000h	; b02d  ..T.P...
	defb 015h,0abh,057h,02bh,005h,002h,001h,000h	; b035  ..W+....
	defb 0c0h,0f0h,0ffh,0ffh,0ffh,0beh,055h,0aah	; b03d  ......U.
	defb 038h,0f3h,0f7h,0aeh,04dh,08ah,004h,000h	; b045  8...M...
	defb 0cfh,0e7h,0cfh,08fh,01dh,03ah,070h,000h	; b04d  .....:p.

; ----------------------------------------------------------------------
; DATOS colores_que_sobran: 48 bytes de colores por filas detras del decorado
;   5, que no los usa: es de un solo color
;   0xb055..0xb085  (48 bytes)
DATA_colores_que_sobran:
	defb 031h,031h,031h,031h,03ch,03ch,03ch,03ch	; b055  1111<<<<
	defb 031h,031h,031h,031h,03ch,03ch,03ch,03ch	; b05d  1111<<<<
	defb 031h,031h,031h,031h,03ch,03ch,03ch,03ch	; b065  1111<<<<
	defb 031h,031h,031h,031h,03ch,03ch,03ch,03ch	; b06d  1111<<<<
	defb 031h,031h,031h,031h,03ch,03ch,03ch,03ch	; b075  1111<<<<
	defb 031h,031h,031h,031h,03ch,03ch,03ch,03ch	; b07d  1111<<<<

; ----------------------------------------------------------------------
; DATOS decorado_6
;   0xb085..0xb1a6  (289 bytes)
DATA_decorado_6:
	defb 0e0h	; b085
	defb 000h,0ffh,000h,066h,000h,0ffh,000h,031h	; b086  ...f...1
	defb 000h,0ffh,000h,0b6h,000h,0ffh,000h,0dah	; b08e  ........
	defb 000h,0ffh,000h,06dh,000h,0ffh,000h,0a9h	; b096  ...m....
	defb 000h,0ffh,000h,072h,000h,0ffh,000h,0ceh	; b09e  ...r....
	defb 000h,0ffh,000h,055h,000h,0ffh,000h,0fch	; b0a6  ...U....
	defb 000h,0ffh,000h,0feh,000h,0ffh,000h,0e7h	; b0ae  ........
	defb 000h,0ffh,07fh,03fh,01fh,009h,016h,020h	; b0b6  ...?... 
	defb 000h,0ffh,0d9h,0bdh,07dh,0fdh,0fdh,07dh	; b0be  ....}..}
	defb 000h,0ffh,021h,0bdh,0bfh,0a1h,0bdh,0bfh	; b0c6  ..!.....
	defb 000h,0ffh,07eh,03dh,017h,017h,02bh,041h	; b0ce  ..~=..+A
	defb 000h,0ffh,0aah,0aah,0ffh,0bfh,09fh,088h	; b0d6  ........
	defb 000h,0ffh,0abh,0abh,0ffh,0fdh,0fbh,00fh	; b0de  ........
	defb 040h,080h,0ffh,000h,07bh,07bh,000h,0ffh	; b0e6  @...{{..
	defb 03dh,01dh,0ffh,000h,06bh,06bh,000h,0ffh	; b0ee  =...kk..
	defb 0a1h,0bdh,0ffh,000h,0deh,0deh,000h,0ffh	; b0f6  ........
	defb 080h,0ffh,07eh,03dh,01fh,023h,041h,080h	; b0fe  ..~=.#A.
	defb 097h,0a0h,0c0h,0ffh,092h,0dbh,0dbh,0ffh	; b106  ........
	defb 0f7h,003h,001h,0ffh,049h,06dh,06dh,0ffh	; b10e  ....Imm.
	defb 0ffh,000h,0ffh,07fh,03fh,01fh,00fh,007h	; b116  ....?...
	defb 0ffh,000h,0feh,0fdh,0fbh,0f7h,0efh,0dfh	; b11e  ........
	defb 0ffh,07fh,07fh,000h,0ffh,0ffh,0c0h,0dbh	; b126  ........
	defb 0ffh,0ffh,0ffh,000h,0ffh,0ffh,001h,075h	; b12e  .......u
	defb 0c1h,09ch,0beh,03eh,05fh,02fh,057h,000h	; b136  ...>_/W.
	defb 0ffh,0f0h,0f5h,075h,005h,075h,005h,075h	; b13e  ...u.u.u
	defb 004h,004h,007h,008h,010h,020h,040h,080h	; b146  ..... @.
	defb 03fh,03fh,0ffh,01fh,00fh,007h,003h,001h	; b14e  ??......
	defb 0dbh,0c0h,0ffh,080h,0ffh,0bfh,09fh,08fh	; b156  ........
	defb 075h,001h,0ffh,003h,0f3h,0ebh,0dbh,0bbh	; b15e  u.......
	defb 02fh,057h,02fh,057h,02fh,057h,02fh,000h	; b166  /W/W/W/.
	defb 005h,075h,005h,075h,005h,075h,005h,000h	; b16e  .u.u.u..
	defb 0fdh,0fch,0fch,0fch,05ch,0ach,055h,0aah	; b176  ....\.U.
	defb 0ffh,0ffh,07fh,03fh,057h,0abh,055h,0aah	; b17e  ...?W.U.
	defb 084h,084h,087h,088h,090h,0a0h,0c0h,0ffh	; b186  ........
	defb 0fbh,0fbh,0fbh,07bh,03bh,01bh,00bh,0ffh	; b18e  ...{;...
	defb 057h,017h,057h,017h,057h,017h,057h,017h	; b196  W.W.W.W.
	defb 07fh,03fh,01fh,00fh,015h,02ah,055h,02ah	; b19e  .?...*U*

; ----------------------------------------------------------------------
; DATOS decorado_3
;   0xb1a6..0xb2ea  (324 bytes)
DATA_decorado_3:
	defb 0f1h,0f1h,0f1h,0f1h,0f1h,0f1h	; b1a6
	defb 0f7h,0f7h,0f7h,0f7h,0f7h,0f7h	; b1ac
	defb 0f5h,0f5h,0f5h,0f5h,0f5h,0f5h	; b1b2
	defb 05fh,05fh,0f5h,0f5h,05fh,05fh	; b1b8
	defb 05fh,05fh,05fh,05fh,05fh,05fh	; b1be
	defb 0f4h,0f4h,0f4h,0f4h,0f4h,0f4h	; b1c4
	defb 000h,000h,000h,082h,0c7h,0ffh,0ffh,0ffh	; b1ca  ........
	defb 000h,004h,00eh,03fh,0ffh,0ffh,0ffh,0ffh	; b1d2  ...?....
	defb 008h,008h,00ch,01ch,0feh,0ffh,0ffh,0ffh	; b1da  ........
	defb 000h,000h,010h,01ch,03fh,0ffh,0ffh,0ffh	; b1e2  ....?...
	defb 008h,00ch,01eh,03fh,07fh,0ffh,0ffh,0ffh	; b1ea  ...?....
	defb 020h,074h,0feh,0ffh,0ffh,0ffh,0ffh,0ffh	; b1f2   t......
	defb 000h,0ffh,000h,0ffh,0ffh,0ffh,0ffh,0ffh	; b1fa  ........
	defb 000h,0ffh,000h,0ffh,0ffh,0ffh,0ffh,0ffh	; b202  ........
	defb 000h,0ffh,000h,0ffh,0ffh,0ffh,0ffh,0ffh	; b20a  ........
	defb 000h,0ffh,000h,0ffh,0ffh,0ffh,0ffh,0ffh	; b212  ........
	defb 000h,0ffh,000h,0ffh,0ffh,0ffh,0ffh,0ffh	; b21a  ........
	defb 000h,0ffh,000h,0ffh,0ffh,0ffh,0ffh,0ffh	; b222  ........
	defb 0ffh,0ffh,0ffh,000h,000h,000h,0ffh,0ffh	; b22a  ........
	defb 0ffh,0f8h,004h,004h,008h,008h,0d0h,0ffh	; b232  ........
	defb 0c2h,002h,002h,001h,001h,001h,000h,0f8h	; b23a  ........
	defb 03fh,000h,000h,000h,000h,001h,08fh,0ffh	; b242  ?.......
	defb 0ffh,0ffh,080h,040h,040h,0ffh,0ffh,0ffh	; b24a  ...@@...
	defb 0ffh,0ffh,03fh,040h,040h,0e0h,0ffh,0ffh	; b252  ..?@@...
	defb 000h,000h,000h,03fh,0ffh,0ffh,0ffh,0ffh	; b25a  ...?....
	defb 000h,000h,078h,0bfh,0bfh,0bfh,0bfh,0bfh	; b262  ..x.....
	defb 0ffh,0ffh,088h,088h,098h,090h,090h,050h	; b26a  .......P
	defb 0ffh,0fch,004h,004h,002h,002h,002h,002h	; b272  ........
	defb 000h,0f0h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b27a  ........
	defb 000h,000h,000h,0f0h,0f7h,0f7h,0f7h,0e7h	; b282  ........
	defb 0ffh,0ffh,0ffh,0ffh,0feh,0feh,0fch,0feh	; b28a  ........
	defb 07fh,07fh,07fh,07fh,0ffh,0ffh,0ffh,0ffh	; b292  ........
	defb 0afh,0afh,0b7h,0b7h,077h,07bh,0fbh,0fbh	; b29a  ....w{..
	defb 0fbh,0f7h,0f7h,0f7h,0f7h,0f7h,0f7h,0f7h	; b2a2  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b2aa  ........
	defb 0dfh,0dfh,0bfh,0bfh,0bfh,0bfh,07fh,07fh	; b2b2  ........
	defb 000h,008h,060h,000h,012h,000h,044h,000h	; b2ba  ..`...D.
	defb 080h,004h,040h,008h,022h,000h,004h,040h	; b2c2  ..@."..@
	defb 080h,010h,002h,000h,088h,000h,001h,0a0h	; b2ca  ........
	defb 028h,080h,012h,080h,009h,000h,005h,040h	; b2d2  (......@
	defb 028h,003h,040h,008h,000h,002h,010h,000h	; b2da  (.@.....
	defb 010h,002h,040h,008h,001h,020h,004h,000h	; b2e2  ..@.. ..

; ----------------------------------------------------------------------
; DATOS decorado_4
;   0xb2ea..0xb40b  (289 bytes)
DATA_decorado_4:
	defb 0a0h	; b2ea
	defb 000h,000h,000h,008h,00ch,01eh,07fh,0ffh	; b2eb  ........
	defb 000h,000h,000h,000h,000h,018h,03eh,0ffh	; b2f3  ......>.
	defb 000h,000h,000h,000h,000h,000h,000h,0c7h	; b2fb  ........
	defb 000h,000h,000h,000h,000h,010h,03bh,0ffh	; b303  ......;.
	defb 000h,000h,000h,000h,000h,000h,000h,0ffh	; b30b  ........
	defb 000h,000h,008h,018h,01ch,03eh,0ffh,0ffh	; b313  .....>..
	defb 0aah,0ffh,0aah,055h,0aah,0fdh,0dfh,07fh	; b31b  ...U....
	defb 0aah,0ffh,0aah,055h,0aah,055h,0fah,0ffh	; b323  ...U.U..
	defb 0aah,0ffh,0aah,055h,0aah,055h,0aah,05fh	; b32b  ...U.U._
	defb 0aah,0ffh,0aah,055h,0aah,057h,0ffh,0fbh	; b333  ...U.W..
	defb 0aah,0ffh,0aah,055h,0aah,055h,0ebh,0feh	; b33b  ...U.U..
	defb 0aah,0ffh,0aah,055h,0aah,057h,0ffh,0f7h	; b343  ...U.W..
	defb 0f7h,0bfh,0fbh,0ffh,0efh,0ffh,0ffh,0fbh	; b34b  ........
	defb 0dfh,0fdh,07fh,0efh,0ffh,0ffh,0ffh,0f7h	; b353  ........
	defb 0ffh,0ebh,07fh,0dfh,0fdh,07fh,0f7h,0ffh	; b35b  ........
	defb 0bfh,0f7h,0fdh,0dfh,0ffh,0ffh,0fbh,0ffh	; b363  ........
	defb 07fh,0dfh,0f7h,0ffh,0fbh,0bfh,0ffh,0ffh	; b36b  ........
	defb 07dh,0dfh,0ffh,0feh,0f7h,0ffh,0feh,0bfh	; b373  }.......
	defb 0ffh,0bfh,0ffh,0fdh,0ffh,0ffh,0ffh,0ffh	; b37b  ........
	defb 0ffh,0ffh,0feh,0ffh,0ffh,0ffh,0ffh,0dfh	; b383  ........
	defb 0ffh,0ffh,0fbh,0ffh,0bfh,0ffh,0ffh,0ffh	; b38b  ........
	defb 0ffh,0bfh,0feh,0ffh,0ffh,0dfh,0ffh,0ffh	; b393  ........
	defb 0ffh,0f7h,0ffh,0ffh,0ffh,0ffh,0bfh,0ffh	; b39b  ........
	defb 0ffh,0ffh,0ffh,0efh,0ffh,0fdh,0ffh,0ffh	; b3a3  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0f7h,0ffh	; b3ab  ........
	defb 0ffh,0ffh,0bfh,0ffh,0ffh,0fbh,0ffh,0ffh	; b3b3  ........
	defb 0ffh,0fbh,0ffh,0ffh,0ffh,0ffh,0ffh,0d5h	; b3bb  ........
	defb 0ffh,0ffh,0ffh,0fbh,0ffh,0ffh,0afh,055h	; b3c3  .......U
	defb 0ffh,0efh,0ffh,0ffh,0ffh,0ffh,0ffh,05fh	; b3cb  ......._
	defb 0ffh,0ffh,0ffh,0fbh,0ffh,0ffh,0efh,0ffh	; b3d3  ........
	defb 0ffh,0ffh,0ffh,055h,0aah,055h,0aah,055h	; b3db  ...U.U.U
	defb 0feh,0f5h,0aah,055h,0aah,055h,0aah,055h	; b3e3  ...U.U.U
	defb 0aah,055h,0aah,055h,0aah,055h,0aah,055h	; b3eb  .U.U.U.U
	defb 0aah,055h,0aah,055h,0aah,055h,0aah,055h	; b3f3  .U.U.U.U
	defb 0aah,055h,0aah,055h,0aah,055h,0aah,055h	; b3fb  .U.U.U.U
	defb 0ffh,05fh,0aah,055h,0aah,055h,0aah,055h	; b403  ._.U.U.U

; ----------------------------------------------------------------------
; DATOS decorado_7
;   0xb40b..0xb54f  (324 bytes)
DATA_decorado_7:
	defb 0f1h,0f1h,0f1h,0f1h,0f1h,0f1h	; b40b
	defb 0f4h,0f4h,0f4h,0f4h,0f4h,0f4h	; b411
	defb 0f4h,0f4h,0f4h,0f4h,0f4h,0f4h	; b417
	defb 0f4h,0f4h,0f4h,0f4h,0f4h,0f4h	; b41d
	defb 0f4h,0f4h,0f4h,0f4h,0f4h,0f4h	; b423
	defb 0f4h,0f4h,0f4h,0f4h,0f4h,0f4h	; b429
	defb 000h,000h,000h,000h,000h,000h,0ffh,0ffh	; b42f  ........
	defb 000h,000h,000h,000h,000h,000h,0ffh,0ffh	; b437  ........
	defb 000h,000h,000h,000h,000h,000h,0ffh,0ffh	; b43f  ........
	defb 000h,000h,000h,000h,000h,000h,0ffh,0ffh	; b447  ........
	defb 000h,000h,000h,000h,000h,000h,0ffh,0ffh	; b44f  ........
	defb 000h,000h,000h,000h,000h,000h,0ffh,0ffh	; b457  ........
	defb 000h,0e7h,000h,0cch,000h,001h,003h,03fh	; b45f  .......?
	defb 000h,039h,000h,08dh,000h,000h,080h,0f0h	; b467  .9......
	defb 000h,03bh,000h,06ch,000h,000h,001h,00eh	; b46f  .;.l....
	defb 000h,085h,000h,00eh,000h,080h,0c0h,070h	; b477  .......p
	defb 000h,079h,000h,0cbh,000h,000h,001h,007h	; b47f  .y......
	defb 000h,0afh,000h,033h,000h,0c0h,0e0h,038h	; b487  ...3...8
	defb 0ech,000h,000h,000h,010h,080h,004h,000h	; b48f  ........
	defb 07fh,013h,005h,040h,000h,000h,004h,000h	; b497  ...@....
	defb 0fbh,09ch,000h,040h,000h,000h,002h,040h	; b49f  ...@...@
	defb 02fh,068h,000h,080h,000h,000h,004h,000h	; b4a7  /h......
	defb 0f8h,00fh,040h,000h,000h,001h,080h,004h	; b4af  ..@.....
	defb 0efh,018h,000h,020h,004h,000h,002h,000h	; b4b7  ... ....
	defb 000h,000h,001h,00fh,0feh,07ch,050h,000h	; b4bf  .....|P.
	defb 000h,060h,0f8h,0bfh,0dbh,018h,000h,004h	; b4c7  .`......
	defb 000h,000h,000h,080h,0ffh,07ah,000h,000h	; b4cf  .....z..
	defb 000h,000h,001h,03fh,0ffh,0f2h,01ch,000h	; b4d7  ...?....
	defb 007h,03fh,0f0h,0f6h,081h,01ch,080h,000h	; b4df  .?......
	defb 000h,080h,0e0h,0fch,0dfh,0b7h,030h,000h	; b4e7  ......0.
	defb 000h,000h,020h,008h,000h,000h,000h,040h	; b4ef  .. ....@
	defb 000h,001h,080h,000h,008h,000h,041h,000h	; b4f7  ......A.
	defb 000h,000h,000h,010h,001h,000h,004h,000h	; b4ff  ........
	defb 000h,040h,004h,000h,000h,000h,000h,000h	; b507  .@......
	defb 000h,000h,000h,002h,000h,001h,080h,000h	; b50f  ........
	defb 000h,010h,000h,002h,008h,000h,000h,000h	; b517  ........
	defb 000h,002h,000h,008h,000h,000h,000h,000h	; b51f  ........
	defb 000h,000h,000h,010h,000h,000h,000h,000h	; b527  ........
	defb 004h,040h,008h,000h,000h,000h,001h,000h	; b52f  .@......
	defb 002h,000h,000h,000h,040h,008h,000h,000h	; b537  ....@...
	defb 000h,000h,000h,004h,000h,000h,080h,000h	; b53f  ........
	defb 000h,040h,000h,008h,010h,000h,000h,000h	; b547  .@......

; ----------------------------------------------------------------------
; DATOS decorado_1
;   0xb54f..0xb670  (289 bytes)
DATA_decorado_1:
	defb 0e0h	; b54f
	defb 01fh,07fh,0bfh,05fh,0abh,055h,022h,000h	; b550  ..._.U".
	defb 0f0h,0fch,0feh,0fch,0eah,054h,0a0h,000h	; b558  .....T..
	defb 01eh,07fh,0ffh,0bfh,05dh,0aah,014h,000h	; b560  ....]...
	defb 070h,0fch,0feh,0feh,0f4h,0a8h,050h,000h	; b568  p.....P.
	defb 01fh,07fh,0f7h,0bah,05dh,0aeh,015h,000h	; b570  ....]...
	defb 080h,0fch,0feh,0feh,07ch,0a8h,040h,000h	; b578  ....|.@.
	defb 000h,00fh,03fh,07fh,0bfh,05dh,0bbh,057h	; b580  ..?..].W
	defb 03fh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0fdh	; b588  ?.......
	defb 0c0h,0f0h,0fch,0fch,0feh,0feh,0eeh,0d4h	; b590  ........
	defb 00fh,03fh,07fh,07fh,0ffh,0ffh,0bbh,0d7h	; b598  .?......
	defb 003h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,07fh	; b5a0  ........
	defb 0c0h,0a0h,050h,0b8h,0fch,0fch,0feh,0feh	; b5a8  ..P.....
	defb 0abh,055h,02bh,055h,02ah,015h,002h,000h	; b5b0  .U+U*...
	defb 0beh,07fh,0eah,055h,0aah,055h,0aah,000h	; b5b8  ...U.U..
	defb 0aah,054h,0a8h,054h,0a8h,050h,080h,000h	; b5c0  .T.T.P..
	defb 0aeh,055h,0aah,055h,02ah,015h,002h,000h	; b5c8  .U.U*...
	defb 0bfh,077h,0aah,055h,0aah,055h,0aah,000h	; b5d0  .w.U.U..
	defb 0aah,054h,0aah,054h,0a8h,050h,080h,000h	; b5d8  .T.T.P..
	defb 000h,000h,003h,00fh,01fh,03fh,02fh,05fh	; b5e0  .....?/_
	defb 00fh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b5e8  ........
	defb 0c1h,0f0h,0fdh,0ffh,0ffh,0ffh,0ffh,0ffh	; b5f0  ........
	defb 0ffh,0bfh,057h,0afh,0ffh,0ffh,0ffh,0ffh	; b5f8  ..W.....
	defb 0c0h,0ffh,0ffh,0ffh,0feh,0ffh,0feh,0ffh	; b600  ........
	defb 000h,0c0h,0e0h,0c0h,0a0h,040h,0a0h,040h	; b608  .....@.@
	defb 02fh,05fh,0bfh,057h,0abh,055h,0aah,055h	; b610  /_.W.U.U
	defb 0ffh,07fh,0bfh,05fh,0bfh,05fh,0bfh,07fh	; b618  ..._._..
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,05fh,0abh,0d5h	; b620  ....._..
	defb 0ffh,0ffh,0ffh,0ffh,0afh,0d7h,0eah,055h	; b628  .......U
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0feh,0fdh	; b630  ........
	defb 0e0h,0fch,0feh,0fch,0fah,0f4h,0aah,054h	; b638  .......T
	defb 02ah,055h,02ah,015h,00ah,005h,000h,000h	; b640  *U*.....
	defb 0bbh,075h,0aah,055h,0aah,055h,0aah,005h	; b648  .u.U.U..
	defb 0eah,0fdh,0bah,055h,0aah,055h,0aah,050h	; b650  ...U.U.P
	defb 0aah,055h,0aah,055h,0aah,055h,00ah,001h	; b658  .U.U.U..
	defb 0aah,055h,0aah,055h,0aah,055h,0aah,040h	; b660  .U.U.U.@
	defb 0a8h,050h,0a8h,050h,0a0h,040h,000h,000h	; b668  .P.P.@..

; ----------------------------------------------------------------------
; DATOS decorado_8: Todo por filas. Sus dibujos y sus colores son los dos
;   bloques siguientes, que tambien son la mole del final
;   0xb670..0xb694  (36 bytes)
DATA_decorado_8:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b670
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b676
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b67c
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b682
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b688
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b68e

; ----------------------------------------------------------------------
; DATOS mole_dibujos: Los 36 caracteres de la ronda 8 y de la mole
;   0xb694..0xb7b4  (288 bytes)
DATA_mole_dibujos:
	defb 0ffh,0ffh,033h,0ffh,06ch,0ffh,0ffh,000h	; b694  ..3.l...
	defb 0ffh,0ffh,03bh,0ffh,067h,0ffh,0ffh,000h	; b69c  ..;.g...
	defb 0ffh,0ffh,03ah,0ffh,074h,0ffh,0ffh,000h	; b6a4  ..:.t...
	defb 0ffh,0ffh,0e7h,0ffh,068h,0ffh,0ffh,000h	; b6ac  ....h...
	defb 0ffh,0ffh,076h,0ffh,03fh,0ffh,0ffh,000h	; b6b4  ..v.?...
	defb 0ffh,0ffh,038h,0ffh,033h,0ffh,0ffh,000h	; b6bc  ..8.3...
	defb 0ffh,0ffh,000h,0e7h,0e7h,000h,0ffh,0ffh	; b6c4  ........
	defb 0ffh,0ffh,000h,034h,034h,000h,0ffh,0ffh	; b6cc  ...44...
	defb 0ffh,0ffh,000h,0aah,0aah,000h,0ffh,0ffh	; b6d4  ........
	defb 0ffh,0ffh,000h,07eh,07eh,000h,0ffh,0ffh	; b6dc  ...~~...
	defb 0ffh,0ffh,000h,0dbh,0dbh,000h,0ffh,0ffh	; b6e4  ........
	defb 0ffh,0ffh,07eh,07eh,07eh,000h,0ffh,0ffh	; b6ec  ..~~~...
	defb 000h,07eh,066h,018h,03ch,018h,066h,07eh	; b6f4  .~f.<.f~
	defb 000h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b6fc  ........
	defb 000h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b704  ........
	defb 000h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b70c  ........
	defb 000h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b714  ........
	defb 000h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b71c  ........
	defb 000h,0ffh,0ffh,0c9h,0c9h,0edh,0edh,0edh	; b724  ........
	defb 000h,0ffh,0ffh,000h,05eh,05eh,05eh,05eh	; b72c  ....^^^^
	defb 000h,0ffh,0ffh,000h,0cch,0cch,032h,032h	; b734  ......22
	defb 000h,0ffh,0ffh,000h,0e6h,0e6h,0e6h,0e6h	; b73c  ........
	defb 000h,0ffh,0ffh,07fh,0fch,0fch,0fch,0fch	; b744  ........
	defb 000h,0ffh,0ffh,0c0h,0e0h,0dch,0fch,0dch	; b74c  ........
	defb 0edh,0ffh,000h,03fh,03fh,03fh,038h,007h	; b754  ...???8.
	defb 000h,0ffh,000h,0fch,0fch,0fch,01ch,0e0h	; b75c  ........
	defb 000h,0ffh,000h,0ffh,0ffh,0ffh,0ffh,0ffh	; b764  ........
	defb 000h,0ffh,000h,0ffh,0ffh,0ffh,0ffh,0ffh	; b76c  ........
	defb 07fh,0ffh,000h,0ffh,0ffh,0ffh,0ffh,0ffh	; b774  ........
	defb 0eah,0ffh,000h,0ffh,0ffh,0ffh,0ffh,0ffh	; b77c  ........
	defb 00fh,00fh,00fh,007h,038h,03fh,03fh,03fh	; b784  ....8???
	defb 0f0h,0f0h,0f0h,0e0h,01ch,0fch,0fch,0fch	; b78c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b794  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b79c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b7a4  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b7ac  ........

; ----------------------------------------------------------------------
; DATOS mole_colores: Y sus colores, fila a fila
;   0xb7b4..0xb8d4  (288 bytes)
DATA_mole_colores:
	defb 0f1h,041h,031h,071h,091h,041h,0f1h,0f1h	; b7b4  .A1q.A..
	defb 0f1h,041h,081h,071h,051h,041h,0f1h,0f1h	; b7bc  .A.qQA..
	defb 0f1h,041h,0a1h,071h,081h,041h,0f1h,041h	; b7c4  .A.q.A.A
	defb 0f1h,041h,081h,071h,0f1h,041h,0f1h,041h	; b7cc  .A.q.A.A
	defb 0f1h,041h,031h,0f1h,0d1h,041h,0f1h,041h	; b7d4  .A1..A.A
	defb 0f1h,041h,071h,071h,081h,041h,0f1h,041h	; b7dc  .Aqq.A.A
	defb 0f1h,041h,041h,0b1h,0a1h,041h,071h,041h	; b7e4  .AA..AqA
	defb 0f1h,041h,041h,031h,021h,041h,071h,041h	; b7ec  .AA1!AqA
	defb 0f1h,041h,041h,0f1h,0f1h,041h,071h,041h	; b7f4  .AA..AqA
	defb 0f1h,041h,041h,081h,081h,041h,071h,041h	; b7fc  .AA..AqA
	defb 0f1h,041h,041h,071h,071h,041h,071h,041h	; b804  .AAqqAqA
	defb 0f1h,041h,051h,051h,0f1h,041h,071h,041h	; b80c  .AQQ.AqA
	defb 041h,071h,051h,081h,081h,081h,071h,051h	; b814  AqQ...qQ
	defb 041h,041h,051h,071h,0f1h,071h,051h,041h	; b81c  AAQq.qQA
	defb 041h,041h,051h,071h,0f1h,071h,051h,041h	; b824  AAQq.qQA
	defb 041h,041h,051h,071h,0f1h,071h,051h,041h	; b82c  AAQq.qQA
	defb 041h,041h,051h,071h,0f1h,071h,051h,041h	; b834  AAQq.qQA
	defb 041h,041h,051h,071h,0f1h,071h,051h,041h	; b83c  AAQq.qQA
	defb 0f1h,0f1h,051h,051h,051h,051h,051h,051h	; b844  ..QQQQQQ
	defb 0f1h,0f1h,051h,051h,0f1h,031h,021h,0c1h	; b84c  ..QQ.1!.
	defb 041h,0f1h,051h,041h,081h,081h,031h,031h	; b854  A.QA..11
	defb 041h,0f1h,051h,041h,0f1h,0b1h,0a1h,0a1h	; b85c  A.QA....
	defb 051h,0f1h,051h,0f1h,051h,051h,051h,051h	; b864  Q.Q.QQQQ
	defb 051h,0f1h,051h,051h,051h,051h,051h,051h	; b86c  Q.QQQQQQ
	defb 051h,051h,051h,0f1h,051h,051h,041h,0f1h	; b874  QQQ.QQA.
	defb 051h,051h,051h,0f1h,051h,051h,041h,0f1h	; b87c  QQQ.QQA.
	defb 041h,051h,041h,041h,051h,051h,071h,071h	; b884  AQAAQQqq
	defb 041h,051h,041h,041h,051h,051h,071h,071h	; b88c  AQAAQQqq
	defb 041h,051h,051h,041h,051h,051h,071h,071h	; b894  AQQAQQqq
	defb 051h,051h,051h,041h,051h,051h,071h,071h	; b89c  QQQAQQqq
	defb 091h,081h,081h,061h,071h,051h,051h,041h	; b8a4  ...aqQQA
	defb 091h,081h,081h,061h,071h,051h,051h,041h	; b8ac  ...aqQQA
	defb 0f1h,0f1h,071h,071h,051h,051h,041h,041h	; b8b4  ..qqQQAA
	defb 0f1h,0f1h,071h,071h,051h,051h,041h,041h	; b8bc  ..qqQQAA
	defb 0f1h,0f1h,071h,071h,051h,051h,041h,041h	; b8c4  ..qqQQAA
	defb 0f1h,0f1h,071h,071h,051h,051h,041h,041h	; b8cc  ..qqQQAA

; ----------------------------------------------------------------------
; DATOS base_de_1_a_5: La base de las rondas 1 a 5: doce caracteres
;   0xb8d4..0xb934  (96 bytes)
DATA_base_de_1_a_5:
	defb 000h,003h,007h,007h,00fh,00fh,00fh,00fh	; b8d4  ........
	defb 0ffh,0ffh,0ffh,0d5h,080h,080h,0e0h,0ffh	; b8dc  ........
	defb 0ffh,0ffh,0ffh,055h,000h,000h,000h,000h	; b8e4  ...U....
	defb 0ffh,0ffh,0ffh,055h,000h,000h,000h,000h	; b8ec  ...U....
	defb 0ffh,0ffh,0ffh,057h,001h,001h,007h,0ffh	; b8f4  ...W....
	defb 000h,0c0h,0e0h,0e0h,0f0h,0f0h,0f0h,0f8h	; b8fc  ........
	defb 01dh,01fh,017h,03bh,02dh,0ebh,015h,002h	; b904  ...;-...
	defb 0ffh,0ffh,0ffh,06fh,0bbh,0eeh,02ah,052h	; b90c  ...o..*R
	defb 0ffh,0ffh,0ffh,0fbh,0ddh,0bbh,095h,008h	; b914  ........
	defb 0ffh,0ffh,0ffh,0fbh,07fh,06dh,029h,055h	; b91c  .....m)U
	defb 0ffh,0ffh,0fdh,0f7h,0abh,07dh,0a8h,044h	; b924  .....}.D
	defb 0e8h,0bch,06ch,0d6h,0f3h,058h,06ch,082h	; b92c  ..l..Xl.

; ----------------------------------------------------------------------
; DATOS base_de_6_a_8: La de las rondas 6 a 8
;   0xb934..0xb994  (96 bytes)
DATA_base_de_6_a_8:
	defb 000h,001h,003h,007h,00fh,007h,00bh,00dh	; b934  ........
	defb 0ffh,0ffh,0eah,0c0h,080h,0c0h,0e0h,0ffh	; b93c  ........
	defb 0ffh,0ffh,0aah,000h,000h,000h,000h,0ffh	; b944  ........
	defb 0ffh,0ffh,0aah,000h,000h,000h,000h,0ffh	; b94c  ........
	defb 0ffh,0ffh,0abh,001h,000h,001h,003h,0ffh	; b954  ........
	defb 000h,080h,0c0h,0e0h,0f0h,0e0h,0d0h,0b0h	; b95c  ........
	defb 00eh,00fh,00fh,00fh,017h,03bh,07dh,0feh	; b964  .....;}.
	defb 0ffh,07fh,080h,0aah,095h,0aah,095h,0aah	; b96c  ........
	defb 0ffh,0ffh,000h,0aah,055h,0aah,055h,0aah	; b974  ....U.U.
	defb 0ffh,0ffh,000h,0aah,055h,0aah,055h,0aah	; b97c  ....U.U.
	defb 0ffh,0feh,001h,0a9h,055h,0a9h,055h,0a9h	; b984  ....U.U.
	defb 070h,0f0h,0f0h,0f0h,0e8h,0dch,0beh,07fh	; b98c  p.......

; ----------------------------------------------------------------------
; DATOS fichas: Diez bytes por especie, de la 1 a la 20: y mas alta, entre
;   cuantas, color, como salen, tres cantidades y tres ritmos
;   0xb994..0xba5c  (200 bytes)
DATA_fichas:
	defb 000h,046h,007h,000h,008h,010h,020h,040h,040h,040h	; b994  .F.... @@@
	defb 014h,05ah,00ah,001h,004h,008h,010h,008h,006h,006h	; b99e  .Z........
	defb 058h,018h,002h,001h,004h,008h,010h,004h,004h,004h	; b9a8  X.........
	defb 048h,028h,008h,001h,004h,008h,00ch,004h,004h,004h	; b9b2  H(........
	defb 032h,01eh,008h,001h,004h,008h,008h,006h,006h,004h	; b9bc  2.........
	defb 028h,032h,00eh,000h,008h,010h,014h,008h,008h,030h	; b9c6  (2.......0
	defb 088h,001h,002h,001h,004h,008h,010h,031h,02fh,02eh	; b9d0  .......1/.
	defb 088h,001h,008h,000h,008h,00ch,010h,030h,030h,030h	; b9da  .......000
	defb 088h,001h,007h,000h,004h,008h,010h,020h,030h,040h	; b9e4  ....... 0@
	defb 008h,001h,002h,001h,004h,008h,010h,031h,02fh,02eh	; b9ee  .......1/.
	defb 008h,001h,008h,000h,008h,00ch,010h,030h,030h,030h	; b9f8  .......000
	defb 008h,001h,007h,000h,004h,008h,010h,020h,030h,040h	; ba02  ....... 0@
	defb 000h,028h,00ah,000h,004h,008h,010h,032h,032h,032h	; ba0c  .(.....222
	defb 040h,001h,005h,001h,004h,008h,010h,004h,004h,004h	; ba16  @.........
	defb 040h,001h,00dh,001h,004h,008h,010h,004h,004h,004h	; ba20  @.........
	defb 088h,001h,00fh,001h,002h,004h,008h,03dh,03ah,035h	; ba2a  .......=:5
	defb 008h,001h,00fh,001h,002h,004h,008h,03dh,03ah,035h	; ba34  .......=:5
	defb 079h,001h,005h,001h,004h,010h,020h,017h,008h,004h	; ba3e  y..... ...
	defb 079h,001h,003h,001h,004h,008h,010h,018h,010h,008h	; ba48  y.........
	defb 079h,001h,009h,001h,004h,008h,010h,018h,010h,008h	; ba52  y.........

; ----------------------------------------------------------------------
; DATOS rondas: Las ocho rondas: dos bytes por suceso, 255 acaba
;   0xba5c..0xbcde  (642 bytes)
DATA_rondas:
	defb 004h,081h,001h,03dh,002h,035h,005h,07dh,02bh,060h,026h,0d2h,01ah,003h,010h,060h	; ba5c  ...=.5.}+`&....`
	defb 001h,092h,050h,0c1h,044h,061h,016h,044h,02ch,07ch,042h,0fdh,001h,052h,044h,09dh	; ba6c  ..P.Da.D,|B..RD.
	defb 001h,05ch,00dh,035h,002h,079h,001h,040h,005h,0fdh,001h,0fch,042h,0fdh,0ffh,080h	; ba7c  .\.5.y.@....B...
	defb 003h,07dh,001h,02ch,003h,031h,001h,08ch,016h,010h,001h,02dh,007h,0fch,007h,07ch	; ba8c  .}.,.1.....-...|
	defb 010h,03ch,003h,085h,007h,04ch,022h,0d7h,047h,08ch,001h,051h,056h,026h,047h,01ch	; ba9c  .<...L".G..QV&G.
	defb 006h,0c5h,010h,085h,012h,0c1h,01ah,02fh,010h,0a5h,012h,0feh,007h,0f9h,006h,0feh	; baac  ......./........
	defb 007h,0f9h,012h,0fah,007h,0feh,05ah,04dh,001h,0fch,006h,0c1h,047h,0d0h,062h,077h	; babc  ......ZM....G.bw
	defb 003h,081h,001h,042h,050h,060h,00eh,0f1h,006h,0eeh,00eh,0f1h,012h,0f9h,007h,080h	; bacc  ...BP`..........
	defb 012h,0fbh,001h,080h,003h,07ah,012h,0fbh,087h,0fch,0ffh,0fch,002h,059h,042h,04dh	; badc  .....z.......YBM
	defb 082h,045h,001h,053h,057h,00eh,00dh,0fdh,04dh,0fdh,08dh,0f1h,013h,0feh,04fh,06dh	; baec  .E.SW...M.....Om
	defb 044h,0fdh,044h,00dh,048h,0fdh,044h,085h,002h,0f1h,00dh,0f2h,052h,0ffh,05bh,023h	; bafc  D.D.H.D.....R.[#
	defb 002h,04dh,002h,029h,001h,016h,053h,0ffh,004h,0adh,004h,029h,052h,085h,052h,0d6h	; bb0c  .M.)..S....)R.R.
	defb 052h,0ffh,05fh,06eh,04dh,0fdh,048h,0feh,001h,07bh,001h,03eh,001h,0fdh,08fh,0feh	; bb1c  R._nM.H..{.>....
	defb 082h,0fch,042h,0feh,053h,0f2h,052h,0beh,053h,0ffh,052h,0ffh,026h,045h,007h,0fch	; bb2c  ..B.S.R.S.R.&E..
	defb 0ffh,080h,045h,079h,010h,0beh,013h,07dh,050h,0a1h,054h,0c9h,090h,047h,003h,085h	; bb3c  ..Ey...}P.T..G..
	defb 003h,085h,043h,085h,047h,0d5h,01bh,0d2h,048h,0fdh,052h,078h,001h,0d7h,050h,0ffh	; bb4c  ..C.G...H.Rx..P.
	defb 001h,0fch,009h,0fdh,053h,0d6h,045h,079h,054h,0feh,05fh,001h,045h,051h,049h,0feh	; bb5c  ....S.EyT._.EQI.
	defb 090h,0feh,041h,0ffh,049h,0feh,063h,02bh,050h,05fh,049h,0fdh,013h,0fdh,014h,0fdh	; bb6c  ..A.I.c+P_I.....
	defb 049h,0feh,052h,0fch,053h,0feh,054h,0feh,089h,0feh,05bh,08eh,052h,0fch,093h,0ffh	; bb7c  I.R.S.T...[.R...
	defb 094h,0ffh,001h,0fch,0ffh,080h,00fh,03dh,042h,08dh,050h,0feh,051h,0feh,044h,081h	; bb8c  .......=B.P.Q.D.
	defb 007h,0fdh,04ah,0fdh,04bh,0fdh,05bh,06dh,090h,022h,091h,07eh,042h,014h,042h,050h	; bb9c  ..J.K.[m.".~B.BP
	defb 001h,0feh,051h,021h,050h,0fdh,049h,01eh,04ch,0feh,084h,0fdh,063h,012h,091h,020h	; bbac  ..Q!P.I.L...c.. 
	defb 090h,034h,05fh,027h,00fh,051h,010h,02ah,046h,0f9h,090h,023h,091h,07bh,004h,081h	; bbbc  .4_'.Q.*F..#.{..
	defb 046h,0fdh,082h,0fdh,001h,0fch,08fh,0fdh,042h,00dh,051h,0a1h,048h,03eh,04bh,0feh	; bbcc  F.......B.Q.H>K.
	defb 001h,0fch,001h,0fch,060h,06dh,001h,0fch,0ffh,080h,050h,01eh,002h,0f1h,00dh,052h	; bbdc  ....`m....P....R
	defb 052h,0ffh,065h,042h,047h,0a2h,044h,00dh,001h,00eh,08dh,00dh,05ch,08dh,089h,0feh	; bbec  R.eBG.D.....\...
	defb 046h,0feh,044h,085h,002h,0fdh,054h,00dh,053h,0fdh,004h,029h,052h,0d6h,086h,0aeh	; bbfc  F.D...T.S..)R...
	defb 009h,00eh,04eh,02ah,054h,00ah,053h,0feh,0a1h,048h,045h,07ah,089h,05eh,052h,084h	; bc0c  ..N*T.S..HEz.^R.
	defb 098h,017h,052h,0bfh,093h,0ffh,082h,00ch,083h,0fch,0ffh,080h,001h,0fch,012h,0fch	; bc1c  ..R.............
	defb 08dh,0fch,083h,004h,084h,004h,082h,07ch,08dh,037h,090h,01fh,012h,07ah,084h,08ah	; bc2c  .......|.7...z..
	defb 001h,01fh,050h,0abh,043h,079h,04eh,02ah,010h,082h,08fh,0fch,050h,01eh,082h,0fdh	; bc3c  ..P.CyN*....P...
	defb 006h,0feh,012h,053h,082h,016h,090h,01eh,083h,02ah,012h,07bh,012h,0fch,001h,0fch	; bc4c  ...S.....*.{....
	defb 0ffh,080h,042h,015h,090h,01fh,091h,03fh,002h,079h,042h,071h,042h,071h,082h,0adh	; bc5c  ..B....?.yBqBq..
	defb 011h,01fh,010h,03fh,098h,017h,004h,09dh,044h,09dh,084h,089h,001h,01eh,050h,01fh	; bc6c  ...?....D.....P.
	defb 051h,03fh,001h,022h,001h,0feh,085h,0ffh,001h,0feh,05dh,08dh,089h,0feh,091h,0feh	; bc7c  Q?."......].....
	defb 08ch,0feh,090h,0feh,012h,0fch,011h,023h,010h,053h,012h,079h,012h,0a2h,012h,0cbh	; bc8c  .......#.S.y....
	defb 012h,0f3h,0a5h,046h,08dh,0fdh,047h,0a2h,04ah,0fdh,04bh,0fdh,001h,0feh,061h,02bh	; bc9c  ...F..G.J.K...a+
	defb 051h,02bh,013h,0ffh,090h,02bh,086h,0feh,091h,0ffh,001h,0fch,0e4h,04bh,043h,029h	; bcac  Q+...+.......KC)
	defb 091h,023h,090h,053h,043h,079h,043h,079h,04eh,02ah,046h,0feh,014h,0feh,082h,0fch	; bcbc  .#.SCyCyN*F.....
	defb 08fh,0feh,082h,0fdh,082h,0fch,051h,023h,050h,017h,012h,0a3h,012h,0ffh,0eah,0f7h	; bccc  ......Q#P.......
	defb 0ffh,080h	; bcdc

; ----------------------------------------------------------------------
; DATOS letras: El juego de letras, del espacio a la Z: 59 caracteres
;   0xbcde..0xbeb6  (472 bytes)
DATA_letras:
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; bcde  ........
	defb 038h,038h,038h,038h,000h,038h,038h,000h	; bce6  8888.88.
	defb 06ch,06ch,06ch,000h,000h,000h,000h,000h	; bcee  lll.....
	defb 033h,07eh,0ech,0cch,0dch,0feh,077h,000h	; bcf6  3~....w.
	defb 0feh,0feh,0feh,0feh,0feh,0feh,0feh,000h	; bcfe  ........
	defb 038h,044h,0bah,0a2h,0bah,044h,038h,000h	; bd06  8D...D8.
	defb 078h,0ech,078h,0deh,0cch,0dch,076h,000h	; bd0e  x.x...v.
	defb 01ch,038h,070h,000h,000h,000h,000h,000h	; bd16  .8p.....
	defb 00ch,038h,070h,070h,070h,038h,00ch,000h	; bd1e  .8ppp8..
	defb 060h,038h,01ch,01ch,01ch,038h,060h,000h	; bd26  `8...8`.
	defb 018h,0dbh,07eh,03ch,07eh,0dbh,018h,000h	; bd2e  ..~<~...
	defb 000h,038h,038h,0feh,038h,038h,000h,000h	; bd36  .88.88..
	defb 000h,000h,000h,000h,000h,038h,038h,060h	; bd3e  .....88`
	defb 000h,000h,000h,07ch,000h,000h,000h,000h	; bd46  ...|....
	defb 000h,000h,000h,000h,000h,060h,060h,000h	; bd4e  .....``.
	defb 000h,000h,000h,00eh,01ch,038h,070h,0e0h	; bd56  .....8p.
	defb 03ch,066h,066h,066h,066h,066h,03ch,000h	; bd5e  <fffff<.
	defb 018h,038h,018h,018h,018h,018h,018h,000h	; bd66  .8......
	defb 03ch,046h,006h,01ch,030h,060h,07eh,000h	; bd6e  <F..0`~.
	defb 03ch,046h,006h,01ch,006h,046h,03ch,000h	; bd76  <F...F<.
	defb 00ch,01ch,02ch,04ch,07eh,00ch,00ch,000h	; bd7e  ..,L~...
	defb 07eh,060h,07ch,006h,006h,006h,07ch,000h	; bd86  ~`|...|.
	defb 01ch,030h,060h,07ch,066h,066h,03ch,000h	; bd8e  .0`|ff<.
	defb 07eh,006h,00ch,00ch,018h,018h,030h,000h	; bd96  ~.....0.
	defb 03ch,066h,066h,03ch,066h,066h,03ch,000h	; bd9e  <ff<ff<.
	defb 03ch,066h,066h,03eh,006h,00ch,038h,000h	; bda6  <ff>..8.
	defb 000h,038h,038h,000h,038h,038h,000h,000h	; bdae  .88.88..
	defb 000h,000h,038h,038h,000h,038h,038h,060h	; bdb6  ..88.88`
	defb 01ch,038h,070h,0e0h,070h,038h,01ch,000h	; bdbe  .8p.p8..
	defb 000h,000h,0f8h,000h,0f8h,000h,000h,000h	; bdc6  ........
	defb 0e0h,070h,038h,01ch,038h,070h,0e0h,000h	; bdce  .p8.8p..
	defb 07ch,0eeh,00eh,01ch,038h,000h,038h,000h	; bdd6  |...8.8.
	defb 07ch,0c6h,006h,076h,0d6h,0d6h,07ch,000h	; bdde  |..v..|.
	defb 078h,0e4h,0e4h,0e4h,0fch,0e4h,0e4h,000h	; bde6  x.......
	defb 0fch,0e6h,0e6h,0fch,0e6h,0e6h,0fch,000h	; bdee  ........
	defb 07ch,0e6h,0e0h,0e0h,0e0h,0e6h,07ch,000h	; bdf6  |.....|.
	defb 0fch,0e6h,0e2h,0e2h,0e2h,0e6h,0fch,000h	; bdfe  ........
	defb 0feh,0e0h,0e0h,0fch,0e0h,0e0h,0feh,000h	; be06  ........
	defb 0feh,0e0h,0e0h,0fch,0e0h,0e0h,0e0h,000h	; be0e  ........
	defb 07ch,0e6h,0e0h,0eeh,0e6h,0e6h,07eh,000h	; be16  |.....~.
	defb 0e6h,0e6h,0e6h,0feh,0e6h,0e6h,0e6h,000h	; be1e  ........
	defb 038h,038h,038h,038h,038h,038h,038h,000h	; be26  8888888.
	defb 01ch,01ch,01ch,01ch,0dch,0dch,078h,000h	; be2e  ......x.
	defb 0e6h,0ech,0f8h,0f8h,0fch,0eeh,0e6h,000h	; be36  ........
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0feh,000h	; be3e  ........
	defb 0e6h,0feh,0feh,0eah,0e2h,0e2h,0e2h,000h	; be46  ........
	defb 0e2h,0f2h,0fah,0feh,0eeh,0e6h,0e2h,000h	; be4e  ........
	defb 07ch,0e2h,0e2h,0e2h,0e2h,0e2h,07ch,000h	; be56  |.....|.
	defb 0fch,0e2h,0e2h,0fch,0e0h,0e0h,0e0h,000h	; be5e  ........
	defb 07ch,0e2h,0e2h,0e2h,0feh,0fch,06eh,000h	; be66  |.....n.
	defb 0fch,0e2h,0e2h,0fch,0ech,0e6h,0e6h,000h	; be6e  ........
	defb 07ch,0e2h,0f0h,07ch,01eh,08eh,07ch,000h	; be76  |..|..|.
	defb 0feh,038h,038h,038h,038h,038h,038h,000h	; be7e  .888888.
	defb 0e2h,0e2h,0e2h,0e2h,0e2h,0e2h,07ch,000h	; be86  ......|.
	defb 0e2h,0e2h,0e2h,0e2h,064h,038h,010h,000h	; be8e  ....d8..
	defb 0e2h,0e2h,0eah,0eah,0feh,0feh,06ch,000h	; be96  ......l.
	defb 0e2h,0f4h,078h,03ch,03eh,04eh,086h,000h	; be9e  ..x<>N..
	defb 0e2h,0f4h,078h,038h,038h,038h,038h,000h	; bea6  ..x8888.
	defb 0feh,00eh,01ch,038h,070h,0e0h,0feh,000h	; beae  ...8p...

; ======================================================================
; CODIGO 0xbeb6..0xbf48  (146 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== BIBLIOTECA DEL COMPILADOR =====
; ----------------------------------------------------------------------
compara_con_signo:		; HL con DE, como numeros con signo
	ld a,h			;beb6
	xor d			;beb7   ; si los dos son del mismo signo...
	jp p,mismo_signo		;beb8   ; los dos iguales
	ld a,d			;bebb   ; el negativo es el menor
	cp h			;bebc
	ret			;bebd
mismo_signo:
	ld a,h			;bebe
	cp d			;bebf
	ret nz			;bec0   ; el alto ya decide
	ld a,l			;bec1
	cp e			;bec2
	ret			;bec3
divide_a:		; A partido por dos, B veces
	inc b			;bec4   ; cero veces vale
divide_a_otra:
	dec b			;bec5
	ret z			;bec6
	and a			;bec7   ; sin acarreo
	rra			;bec8
	jp divide_a_otra		;bec9   ; y otra vuelta
divide_por_dos:		; HL partido por dos B veces
	inc b			;becc
divide_por_dos_otra:
	dec b			;becd
	ret z			;bece
	and a			;becf   ; sin acarreo
	ld a,h			;bed0
	rra			;bed1
	ld h,a			;bed2
	ld a,l			;bed3
	rra			;bed4
	ld l,a			;bed5
	jp divide_por_dos_otra		;bed6   ; y otra vuelta
dobla_a:		; A por dos, B veces
	inc b			;bed9
dobla_a_otra:
	dec b			;beda
	ret z			;bedb
	add a,a			;bedc
	jp dobla_a_otra		;bedd   ; y otra vuelta
dobla_hl:		; HL por dos, B veces
	inc b			;bee0
dobla_hl_otra:
	dec b			;bee1
	ret z			;bee2
	add hl,hl			;bee3
	jp dobla_hl_otra		;bee4   ; y otra vuelta
divide:		; A entre B: el cociente en A y el resto en B
	ld l,a			;bee7
	ld h,000h		;bee8
	ld c,008h		;beea   ; ocho bits
divide_bit:
	add hl,hl			;beec
	ld a,h			;beed
	jp c,divide_cabe		;beee
	cp b			;bef1   ; cabe el divisor?
	jp c,divide_siguiente		;bef2
divide_cabe:
	sub b			;bef5
	inc l			;bef6
	ld h,a			;bef7
divide_siguiente:
	dec c			;bef8
	jp nz,divide_bit		;bef9   ; los ocho
	ld a,l			;befc
	ld b,h			;befd
	ret			;befe
divide_16:		; HL entre DE: el cociente en HL y el resto en DE
	ld b,d			;beff
	ld c,e			;bf00
	ld de,00000h		;bf01
	ld a,010h		;bf04   ; dieciseis bits
divide_16_bit:
	push af			;bf06
	add hl,hl			;bf07
	ld a,e			;bf08
	rla			;bf09
	ld e,a			;bf0a
	ld a,d			;bf0b
	rla			;bf0c
	ld d,a			;bf0d
	jp c,divide_16_cabe		;bf0e   ; no cabia en 16 bits: resta
	ld a,e			;bf11
	sub c			;bf12   ; la resta de 16 bits, para comparar
	ld a,d			;bf13
	sbc a,b			;bf14
	jp c,divide_16_siguiente		;bf15   ; no cabe
divide_16_cabe:
	ld a,e			;bf18
	sub c			;bf19
	ld e,a			;bf1a
	ld a,d			;bf1b
	sbc a,b			;bf1c
	ld d,a			;bf1d
	inc l			;bf1e
divide_16_siguiente:
	pop af			;bf1f
	dec a			;bf20
	jp nz,divide_16_bit		;bf21   ; los dieciseis
	ret			;bf24
multiplica:		; A por B, en A
	ld h,a			;bf25
	xor a			;bf26
	ld c,008h		;bf27
multiplica_bit:
	add a,a			;bf29
	add hl,hl			;bf2a
	jp nc,multiplica_siguiente		;bf2b
	add a,b			;bf2e
multiplica_siguiente:
	dec c			;bf2f
	jp nz,multiplica_bit		;bf30   ; los ocho
	ret			;bf33
multiplica_16:		; HL por DE, en HL
	ld b,h			;bf34
	ld c,l			;bf35
	ld hl,00000h		;bf36
	ld a,010h		;bf39
multiplica_16_bit:
	add hl,hl			;bf3b
	ex de,hl			;bf3c
	add hl,hl			;bf3d
	ex de,hl			;bf3e
	jp nc,multiplica_16_siguiente		;bf3f
	add hl,bc			;bf42
multiplica_16_siguiente:
	dec a			;bf43
	jp nz,multiplica_16_bit		;bf44   ; los dieciseis
	ret			;bf47

; ----------------------------------------------------------------------
; DATOS relleno: Ceros hasta el final
;   0xbf48..0xc000  (184 bytes)
DATA_relleno:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bf48  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bf58  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bf68  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bf78  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bf88  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bf98  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bfa8  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bfb8  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bfc8  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bfd8  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bfe8  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; bff8  ........
