extends CharacterBody2D


const SPEED = 125
const JUMP_VELOCITY = -225
const SLIDE_SPEED = 200
const SLIDE_DURATION = 0.5

@onready var anim = $Sprite2D

# Variables de combate
var attack_combo = 0
var is_attacking = false
var attack_timer = 0.0
var attack_cooldown = 0.3
var combo_window = 0.8  # Tiempo para continuar el combo
var combo_timer = 0.0

# Variables de estado
var health = 100
var max_health = 100
var is_dead = false
var is_hurt = false
var hurt_timer = 0.0
var hurt_duration = 0.3
var is_invulnerable = false
var invulnerable_timer = 0.0
var invulnerable_duration = 1.0

# Variables de movimiento
var is_crouching = false
var is_sliding = false
var slide_timer = 0.0

# Variables de escalada
var is_grabbing_ledge = false
var can_grab_ledge = true
var ledge_grab_position = Vector2.ZERO


func _ready() -> void:
	# Configuración inicial
	pass


func _physics_process(delta: float) -> void:
	# No procesar si está muerto
	if is_dead:
		return
	
	# Actualizar temporizadores
	update_timers(delta)
	
	# Aplicar gravedad si no está agarrado del borde
	if not is_on_floor() and not is_grabbing_ledge:
		velocity += get_gravity() * delta
	
	# Si está grabbing ledge, manejar ese estado
	if is_grabbing_ledge:
		handle_ledge_grab()
		move_and_slide()
		update_animations(0)
		return
	
	# Si está atacando o herido, limitar movimiento
	if is_attacking or is_hurt:
		velocity.x = move_toward(velocity.x, 0, SPEED * 2)
		move_and_slide()
		update_animations(0)
		return
	
	# Manejar ataque
	if Input.is_action_just_pressed("ui_accept") and not is_attacking and is_on_floor():
		start_attack()
	
	# Obtener dirección de movimiento
	var direction := Input.get_axis("ui_left", "ui_right")
	
	# Manejar agacharse y deslizamiento
	handle_crouch_and_slide(direction, delta)
	
	# Manejar salto
	if Input.is_action_just_pressed("ui_up") and is_on_floor() and not is_crouching:
		velocity.y = JUMP_VELOCITY
		is_sliding = false
	
	# Manejar movimiento horizontal si no está deslizándose
	if not is_sliding:
		if direction and not is_crouching:
			velocity.x = direction * SPEED
		else:
			velocity.x = move_toward(velocity.x, 0, SPEED)
	
	# Detectar y agarrar bordes
	if not is_on_floor() and velocity.y > 0 and can_grab_ledge:
		detect_and_grab_ledge()
	
	move_and_slide()
	update_animations(direction)


func update_timers(delta: float) -> void:
	# Timer de ataque
	if attack_timer > 0:
		attack_timer -= delta
		if attack_timer <= 0:
			is_attacking = false
			attack_combo = 0
	
	# Timer de combo
	if combo_timer > 0:
		combo_timer -= delta
		if combo_timer <= 0:
			attack_combo = 0
	
	# Timer de daño
	if hurt_timer > 0:
		hurt_timer -= delta
		if hurt_timer <= 0:
			is_hurt = false
	
	# Timer de invulnerabilidad
	if invulnerable_timer > 0:
		invulnerable_timer -= delta
		if invulnerable_timer <= 0:
			is_invulnerable = false
	
	# Timer de deslizamiento
	if slide_timer > 0:
		slide_timer -= delta
		if slide_timer <= 0:
			is_sliding = false


func handle_crouch_and_slide(direction: float, delta: float) -> void:
	# Detectar input de agacharse
	var crouch_input = Input.is_action_pressed("ui_down")
	
	if crouch_input and is_on_floor():
		# Si está corriendo y presiona agacharse, deslizarse
		if abs(velocity.x) > SPEED * 0.5 and not is_crouching and not is_sliding:
			start_slide(direction)
		else:
			is_crouching = true
	else:
		is_crouching = false
	
	# Manejar deslizamiento
	if is_sliding:
		# Mantener velocidad del deslizamiento
		if slide_timer > 0:
			# El deslizamiento mantiene la velocidad y dirección inicial
			pass
		else:
			is_sliding = false


func start_slide(direction: float) -> void:
	is_sliding = true
	slide_timer = SLIDE_DURATION
	velocity.x = sign(direction) * SLIDE_SPEED if direction != 0 else sign(velocity.x) * SLIDE_SPEED


func start_attack() -> void:
	if is_attacking:
		return
	
	is_attacking = true
	attack_combo += 1
	
	# Limitar combo a 3 ataques
	if attack_combo > 3:
		attack_combo = 1
	
	# Reproducir animación de ataque correspondiente
	match attack_combo:
		1:
			anim.play("attack1")
			attack_timer = 0.4
		2:
			anim.play("attack2")
			attack_timer = 0.5
		3:
			anim.play("attack3")
			attack_timer = 0.5
	
	# Reiniciar timer de combo
	combo_timer = combo_window


func take_damage(amount: int) -> void:
	if is_invulnerable or is_dead:
		return
	
	health -= amount
	
	if health <= 0:
		health = 0
		die()
	else:
		is_hurt = true
		hurt_timer = hurt_duration
		is_invulnerable = true
		invulnerable_timer = invulnerable_duration
		anim.play("hurt")
		
		# Pequeño knockback
		velocity.x = -sign(velocity.x) * 100 if velocity.x != 0 else -100
		velocity.y = -100


func die() -> void:
	is_dead = true
	velocity = Vector2.ZERO
	anim.play("die")
	# Aquí podrías añadir lógica de game over


func detect_and_grab_ledge() -> void:
	# Detectar pared adelante
	var direction_check = 1 if anim.flip_h == false else -1
	
	# Raycast simple para detectar borde
	# Nota: Para una implementación completa, necesitarías usar RayCast2D nodes
	# Por ahora, esta es una versión simplificada
	
	# Esta es una versión básica - en un juego real usarías RayCast2D
	pass


func handle_ledge_grab() -> void:
	velocity = Vector2.ZERO
	
	# Escalar con flecha arriba
	if Input.is_action_just_pressed("ui_up"):
		climb_ledge()
	# Saltar del borde con espacio
	elif Input.is_action_just_pressed("ui_accept"):
		jump_from_ledge()
	# Soltar con flecha abajo
	elif Input.is_action_just_pressed("ui_down"):
		release_ledge()


func climb_ledge() -> void:
	is_grabbing_ledge = false
	anim.play("crnr-clmb")
	# Mover al jugador arriba del borde
	position.y -= 20
	can_grab_ledge = false
	await get_tree().create_timer(0.5).timeout
	can_grab_ledge = true


func jump_from_ledge() -> void:
	is_grabbing_ledge = false
	velocity.y = JUMP_VELOCITY
	velocity.x = -sign(anim.flip_h) * SPEED
	anim.play("crnr-jmp")
	can_grab_ledge = false
	await get_tree().create_timer(0.3).timeout
	can_grab_ledge = true


func release_ledge() -> void:
	is_grabbing_ledge = false
	can_grab_ledge = false
	await get_tree().create_timer(0.2).timeout
	can_grab_ledge = true


func update_animations(direction: float) -> void:
	# No cambiar animación si está muerto
	if is_dead:
		return
	
	# No cambiar animación durante hurt
	if is_hurt:
		return
	
	# No cambiar durante ataque (dejar que termine)
	if is_attacking:
		return
	
	# No cambiar durante escalada
	if is_grabbing_ledge:
		if anim.animation != "crnr-grb":
			anim.play("crnr-grb")
		return
	
	# Voltear el sprite según la dirección
	if direction > 0:
		anim.flip_h = false
	elif direction < 0:
		anim.flip_h = true
	
	# Deslizamiento
	if is_sliding:
		if anim.animation != "slider":
			anim.play("slider")
		return
	
	# Agacharse
	if is_crouching and is_on_floor():
		if anim.animation != "crouch":
			anim.play("crouch")
		return
	
	# En el aire
	if not is_on_floor():
		# Cayendo
		if velocity.y > 0:
			if anim.animation != "fall":
				anim.play("fall")
		# Saltando (subiendo)
		else:
			if anim.animation != "jump":
				anim.play("jump")
		return
	
	# En el suelo
	if direction != 0:
		# Corriendo
		if anim.animation != "run":
			anim.play("run")
	else:
		# Idle
		if anim.animation != "idle":
			anim.play("idle")
