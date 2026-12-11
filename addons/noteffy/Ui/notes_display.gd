@tool
extends Control

var checked_icon :Texture2D = EditorInterface.get_editor_theme().get_icon("GuiChecked","EditorIcons") if Engine.is_editor_hint() else null
var unchecked_icon : Texture2D = EditorInterface.get_editor_theme().get_icon("GuiUnchecked","EditorIcons") if Engine.is_editor_hint() else null
var link_icon : Texture2D = EditorInterface.get_editor_theme().get_icon("FileAccess","EditorIcons") if Engine.is_editor_hint() else null

@onready var label: RichTextLabel = %Label
@onready var menu_button: MenuButton = %MenuButton

func _ready() -> void:
	label.meta_clicked.connect(_on_meta_clicks)
	await get_tree().physics_frame
	display_comments()
	menu_button.get_popup().id_pressed.connect(_on_menu_button_pressed)

func reload(resource: Resource):
	if not resource is GDScript and resource:
		return
	Comments.load_comments()
	display_comments()
	if ProjectSettings.get_setting("noteffy/preferences/export_on_save"):
		Comments.create_md(ProjectSettings.get_setting("noteffy/export/default_path") + ProjectSettings.get_setting("noteffy/export/file_name") + ".md")
		if not Engine.is_editor_hint():
			return
		EditorInterface.get_resource_filesystem().scan()

func _on_menu_button_pressed(id: int):
	match id:
		0:
			reload(null)
		1:
			DisplayServer.clipboard_set(Comments.get_md_string())
		2:
			Comments.create_md(ProjectSettings.get_setting("noteffy/export/default_path") + ProjectSettings.get_setting("noteffy/export/file_name") + ".md")
			EditorInterface.get_resource_filesystem().scan()
		3:
			var dialog : FileDialog = FileDialog.new()
			dialog.recent_list_enabled = true
			dialog.add_filter("*.md")
			dialog.file_selected.connect(_on_file_selected,CONNECT_ONE_SHOT)
			dialog.get_cancel_button().pressed.connect(_on_cancel.bind(dialog))
			EditorInterface.popup_dialog_centered_ratio(dialog,0.7)
			EditorInterface.get_resource_filesystem().scan()

func _on_file_selected(path):
	Comments.create_md(path)

func _on_cancel(dialog : FileDialog):
	dialog.files_selected.disconnect(_on_file_selected)

func display_comments():
	label.text =  ""
	var comments : Dictionary = Comments.default_filter()
	for i in comments:
		label.push_bold()
		label.push_font_size(30)
		label.add_text(i.capitalize())
		label.pop_all()
		label.newline()
		label.add_hr(90,1,Color(1,1,1,0.5))
		label.newline()
		if comments[i]["not"]:
			label.push_bold()
			label.push_font_size(20)
			label.add_text("Notes:")
			label.pop_all()
			label.newline()
			label.push_list(1,RichTextLabel.LIST_DOTS,false)
			for c in comments[i]["not"]:
				add_comment_content(c)
				label.newline()
			label.pop_all()
		if comments[i]["todo"] or comments[i]["crit"] or comments[i]["norm"]:
			label.newline()
			label.push_bold()
			label.push_font_size(20)
			label.add_text("To-dos:")
			label.pop_all()
			label.newline()
		if comments[i]["todo"]:
			label.push_list(1,RichTextLabel.LIST_DOTS,false)
			for c in comments[i]["todo"]:
				add_comment_content(c)
				label.newline()
			label.pop()
		if comments[i]["norm"]:
			label.push_bold()
			label.push_font_size(16)
			label.add_text("Normal:")
			label.pop_all()
			label.newline()
			label.push_list(2,RichTextLabel.LIST_DOTS,false)
			for c in comments[i]["norm"]:
				add_comment_content(c)
				label.newline()
			label.pop()
		if comments[i]["crit"]:
			label.push_bold()
			label.push_font_size(16)
			label.add_text("Critical:")
			label.pop_all()
			label.newline()
			label.push_list(2,RichTextLabel.LIST_DOTS,false)
			for c in comments[i]["crit"]:
				add_comment_content(c)
				label.newline()
			label.pop()
		label.newline()

func add_comment_content(comment : Dictionary):
	if comment["type"] == "TODO":
		if comment["completed"]:
			label.push_meta("{\"type\":\"checked\",\"line\":%s,\"line_start\":%s,\"path\": \"%s\"}" % [comment["comment_line"],comment["comment_start"],comment["path"]],RichTextLabel.META_UNDERLINE_NEVER)
			if Engine.is_editor_hint():
				label.add_image(checked_icon)
			else:
				label.add_text("[uncheck]")
			label.pop()
			label.add_text(" ")
		else:
			label.push_meta("{\"type\":\"unchecked\",\"line\":%s,\"line_start\":%s,\"path\": \"%s\"}" % [comment["comment_line"],comment["comment_start"],comment["path"]],RichTextLabel.META_UNDERLINE_NEVER)
			if Engine.is_editor_hint():
				label.add_image(unchecked_icon)
			else:
				label.add_text("[check]")
			label.pop()
			label.add_text(" ")

	label.add_text(comment["comment_content"] + " ")
	label.push_meta("{\"type\" : \"goto\",\"path\":\"%s\",\"line\":%d,\"start\": %s}" % [comment["path"],comment["comment_line"],comment["comment_start"]],RichTextLabel.META_UNDERLINE_NEVER,"open %s at line: %s" % [comment["path"],comment["comment_line"] + 1])
	if Engine.is_editor_hint():
		label.add_image(link_icon)
	else:
		label.add_text("[goto]")
	label.pop()
	if comment["includes_code"]:
		label.push_list(0,RichTextLabel.LIST_DOTS,false,"")
		label.newline()
		label.push_table(1,INLINE_ALIGNMENT_CENTER,)
		label.push_cell()
		label.set_cell_row_background_color(Color(0.3,0.3,0.3,0.2),Color(1,1,1,0.1))
		label.set_cell_padding(Rect2(12,0,12,0))
		label.push_mono()
		label.newline()
		for i in comment["included_code"]:
			label.add_text(i)
			label.newline()
		label.newline()
		label.pop()
		label.pop()
		label.pop()
		label.newline()
		label.add_text(" ")
		label.pop()

func _on_meta_clicks(meta: String):
	var dict = str_to_var(meta)
	if not dict.has("type"):
		return
	if dict["type"] == "goto":
		EditorInterface.set_main_screen_editor("Script")
		EditorInterface.edit_script(load(dict["path"]),int(dict["line"]) +1,int(dict["start"]))
	if dict["type"] == "checked":
		try_to_edit(dict["path"],int(dict["line"]))
	if dict["type"] == "unchecked":
		try_to_edit(dict["path"],int(dict["line"]))

func try_to_edit(path : String,_line: int):
	var script : GDScript = load(path)
	var script_string : String = script.source_code
	var lines = script_string.split("\n")
	var target_line = lines[_line].split("#",true,1)
	var comment = target_line[1]
	if comment.contains("DONE"):
		comment = comment.replace("DONE", "")
		comment = comment.strip_edges()
	else:
		comment = "DONE " +comment.replace("#","").strip_edges()
	var final_line = target_line[0] + "#" + comment
	lines.remove_at(_line)
	lines.insert(_line,final_line)
	script.source_code = "".join(Array(lines).map(func(i : String): return i + "\n")).left(-1)
	ResourceSaver.save(script,path)
	await get_tree().create_timer(0.125).timeout
	reload(script)

	if not Engine.is_editor_hint():
		return
	EditorInterface.edit_script(script)
	await get_tree().physics_frame
	EditorInterface.get_script_editor().reload_open_files()
