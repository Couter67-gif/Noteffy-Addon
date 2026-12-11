@tool
extends EditorPlugin


var dock : EditorDock

var control : Control 

func _enable_plugin() -> void:
	add_autoload_singleton("Comments","comments_gatherer.gd")

func _disable_plugin() -> void:
	remove_autoload_singleton("Comments")

func _enter_tree() -> void:
	control = preload("./Ui/notes_display.tscn").instantiate()
	dock = EditorDock.new()
	dock.title = "Notes"
	dock.default_slot = EditorDock.DOCK_SLOT_LEFT_BR
	var dock_content = control
	dock.add_child(dock_content)
	add_dock(dock)
	resource_saved.connect(control.reload)
	
	var settings = ProjectSettings

	if not settings.has_setting("noteffy/export/default_path"):
		settings.set_setting("noteffy/export/default_path","")
		settings.add_property_info({
			"name" : "noteffy/export/default_path",
			"type": TYPE_STRING,
			"hint": PROPERTY_HINT_DIR
		})
		settings.set_initial_value("noteffy/export/default_path","")

	if not settings.has_setting("noteffy/export/file_name"):
		settings.set_setting("noteffy/export/file_name","MyNote")
		settings.add_property_info({
			"name" : "noteffy/export/file_name",
			"type": TYPE_STRING,
		})
		settings.set_initial_value("noteffy/export/file_name","MyNote")

	if not settings.has_setting("noteffy/preferences/excluded_folders"):
		settings.set_setting("noteffy/preferences/excluded_folders",PackedStringArray())
		settings.add_property_info({
			"name" : "noteffy/preferences/excluded_folders",
			"type": TYPE_PACKED_STRING_ARRAY,
			"hint" : PROPERTY_HINT_DIR,
		})
		settings.set_initial_value("noteffy/preferences/excluded_folders",PackedStringArray())

	if not settings.has_setting("noteffy/preferences/export_on_save"):
		settings.set_setting("noteffy/preferences/export_on_save",false)
		settings.add_property_info({
			"name" : "noteffy/preferences/export_on_save",
			"type": TYPE_BOOL,
		})
		settings.set_initial_value("noteffy/preferences/export_on_save",false)


func _exit_tree() -> void:
	remove_dock(dock)
