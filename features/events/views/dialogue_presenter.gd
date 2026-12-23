class_name DialoguePresenter
extends RefCounted

signal advance_requested
signal choice_requested(choice_id: StringName)

var _layout: DialogueLayout
var _active_page: EventPageDefinition
var _active_choice_ids: Dictionary = {}


func _init(layout: DialogueLayout) -> void:
	_layout = layout
	_layout.advance_requested.connect(_on_layout_advance_requested)
	_layout.choice_selected.connect(_on_layout_choice_selected)


func present_page(page: EventPageDefinition, waiting_for_action: bool = false) -> void:
	if page == null:
		push_error("Cannot present a null event page.")
		return

	_active_page = page
	_active_choice_ids.clear()
	var presented_choices: Array[Dictionary] = []
	for choice: EventChoiceDefinition in page.choices:
		if choice == null:
			continue
		_active_choice_ids[choice.id] = true
		presented_choices.append({
			"id": choice.id,
			"text": TranslationServer.translate(choice.text_key),
		})

	_layout.display_page(
		TranslationServer.translate(page.text_key),
		presented_choices,
		waiting_for_action
	)


func submit_advance() -> bool:
	if _active_page == null or not _active_choice_ids.is_empty():
		return false
	advance_requested.emit()
	return true


func submit_choice(choice_id: StringName) -> bool:
	if _active_page == null or not _active_choice_ids.has(choice_id):
		return false
	choice_requested.emit(choice_id)
	return true


func unlock_input() -> void:
	_layout.unlock_input()


func set_waiting_for_action(waiting: bool) -> void:
	_layout.set_waiting_for_action(waiting)


func close() -> void:
	_active_page = null
	_active_choice_ids.clear()
	_layout.hide_dialogue()


func dispose() -> void:
	close()
	if _layout.advance_requested.is_connected(_on_layout_advance_requested):
		_layout.advance_requested.disconnect(_on_layout_advance_requested)
	if _layout.choice_selected.is_connected(_on_layout_choice_selected):
		_layout.choice_selected.disconnect(_on_layout_choice_selected)


func _on_layout_advance_requested() -> void:
	submit_advance()


func _on_layout_choice_selected(choice_id: StringName) -> void:
	submit_choice(choice_id)
