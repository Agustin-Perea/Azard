class_name DialogueLayout
extends Control

signal advance_requested
signal choice_selected(choice_id: StringName)

@export var char_delay: float = 0.05

@onready var text_label: RichTextLabel = $RichTextLabel
@onready var feedback_text_label: RichTextLabel = $feedback_text_label
@onready var timer: Timer = $Timer
@onready var button_next: Button = $ButtonNext
@onready var button_option_template: Button = $VBoxContainer/ButtonOption

@onready var _options_container: VBoxContainer = $VBoxContainer
var _choice_buttons: Array[Button] = []
var _current_choices: Array[Dictionary] = []
var _is_writing := false
var _waiting_for_action := false
var _input_locked := false


func _ready() -> void:
	timer.timeout.connect(_show_next_character)
	button_next.pressed.connect(_on_button_next_pressed)
	button_option_template.hide()
	feedback_text_label.bbcode_enabled = true
	feedback_text_label.text = ""
	#_create_options_container()
	hide()


func display_page(
	dialogue_text: String,
	choices: Array[Dictionary],
	waiting_for_action: bool = false
) -> void:
	_clear_choice_buttons()
	_current_choices = choices.duplicate()
	_waiting_for_action = waiting_for_action
	_input_locked = false
	show()

	text_label.text = dialogue_text
	text_label.visible_characters = 0
	button_next.show()
	_is_writing = true
	timer.wait_time = char_delay

	if text_label.get_parsed_text().is_empty():
		_finish_writing()
	else:
		_update_feedback_text()
		timer.start()


func hide_dialogue() -> void:
	timer.stop()
	_is_writing = false
	_waiting_for_action = false
	_input_locked = true
	_clear_choice_buttons()
	text_label.clear()
	_update_feedback_text()
	hide()


func unlock_input() -> void:
	if visible:
		_input_locked = false


func set_waiting_for_action(waiting: bool) -> void:
	_waiting_for_action = waiting
	_update_feedback_text()


func _create_options_container() -> void:
	_options_container = VBoxContainer.new()
	_options_container.anchor_left = 0.3
	_options_container.anchor_top = 1.0
	_options_container.anchor_right = 0.7
	_options_container.anchor_bottom = 1.0
	_options_container.offset_top = -520.0
	_options_container.offset_bottom = -200.0
	_options_container.add_theme_constant_override("separation", 12)
	add_child(_options_container)


func _show_next_character() -> void:
	text_label.visible_characters += 1
	if text_label.visible_characters >= text_label.get_parsed_text().length():
		_finish_writing()


func _finish_writing() -> void:
	timer.stop()
	_is_writing = false
	text_label.visible_characters = -1
	_update_feedback_text()

	if _current_choices.is_empty():
		button_next.show()
		return

	button_next.hide()
	_create_choice_buttons()


func _create_choice_buttons() -> void:
	for choice: Dictionary in _current_choices:
		var choice_id := StringName(choice.get("id", &""))
		if choice_id.is_empty():
			continue

		var button := button_option_template.duplicate() as Button
		button.name = "Choice_%s" % choice_id
		button.text = str(choice.get("text", ""))
		button.visible = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, 64.0)
		button.pressed.connect(_on_choice_button_pressed.bind(choice_id))
		_options_container.add_child(button)
		_choice_buttons.append(button)

	_options_container.visible = not _choice_buttons.is_empty()


func _update_feedback_text() -> void:
	if _is_writing or _waiting_for_action:
		feedback_text_label.text = "[wave]...[/wave]"
	else:
		feedback_text_label.text = ""


func _clear_choice_buttons() -> void:
	for button: Button in _choice_buttons:
		_options_container.remove_child(button)
		button.queue_free()
	_choice_buttons.clear()
	_options_container.visible = false


func _on_button_next_pressed() -> void:
	if _input_locked:
		return
	if _is_writing:
		_finish_writing()
	elif _current_choices.is_empty():
		_input_locked = true
		advance_requested.emit()


func _on_choice_button_pressed(choice_id: StringName) -> void:
	if _input_locked:
		return
	_input_locked = true
	choice_selected.emit(choice_id)
