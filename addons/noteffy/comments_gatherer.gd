@tool
extends Node

signal initialized

var except : Array = ["res://.godot/"]

var all_comements : Array
var control : Control

func _ready() -> void:
	load_comments()
	if control:
		control.initialized_by_plugin()

	default_filter()

func load_comments():
	all_comements.clear()
	var folder = ProjectSettings.get_setting("noteffy/preferences/excluded_folders")
	if folder:
		for i in folder:
			except.append(i)
	var search_dirs = get_all_dir()
	for i in search_dirs: 
		for f in DirAccess.get_files_at(i):
			if f.ends_with(".gd"):
				parse(i+f)

func get_all_dir() -> PackedStringArray:
	var root = "res://"
	return dirs(root,[])

func dirs(path: String, array : PackedStringArray) -> PackedStringArray:
	array.push_back(path)
	for p in DirAccess.get_directories_at(path):
		p = path + p + "/"
		if p in except:
			continue
		array = dirs(p, array)
	return array

func parse(path : String):
	var file : Script = load(path)
	if not file:
		return
	var text = file.source_code.split("\n")
	var comments : Array = get_comments_lines(text)
	if not comments:
		return
	classify(comments)
	prioritise(comments)
	urgency(comments)
	topics(comments)
	for i in comments:
		i["comment_content"] = i["comment_content"].strip_edges()
		i["path"] = path
	all_comements.append_array(comments)

func get_comments_lines(script_string : PackedStringArray) -> Array[Dictionary]:
	var array : Array
	for i in script_string.size():
		var dict : Dictionary = {}
		if script_string[i] == "":
			continue
		dict["comment_start"] = script_string[i].find("#")
		if dict["comment_start"] == -1:
			continue
		var line = script_string[i].split("#",true,1)
		dict["comment_content"] =  line[1]
		if dict["comment_content"].contains("\'"):
			if not line[0].count("\'") % 2 == 0:
				continue
		if dict["comment_content"].contains("\""):
			if not line[0].count("\"") % 2 == 0:
				continue
		dict["comment_line"] = i

		if  dict["comment_content"].strip_edges().ends_with("Include"):
			dict["includes_code"] = true
			var current_line : int = i + 1
			dict["comment_content"] = dict["comment_content"].replace("Include","")
			dict["included_code"] = []
			while current_line <= script_string.size() - 1:
				if script_string[current_line].replace("\t","").begins_with("#IncludeEnd"):
					dict["inclusion_end"] = current_line
					break
				dict["included_code"].append(script_string[current_line])
				current_line += 1
		else :
			dict["includes_code"] = false

		array.append(dict)
	return array

func classify(comments : Array):
	for i in comments:
		if i["comment_content"].contains("NOTE"):
			var pos = i["comment_content"].find("NOTE")
			i["type"] = "NOTE"
			i["comment_content"] = i["comment_content"].replace("NOTE","")
			if i["comment_content"].find(":",pos) != -1:
				if i["comment_content"].find(":",pos) - pos > 1:
					continue
				i["comment_content"] = i["comment_content"].erase(i["comment_content"].find(":",pos))
		elif i["comment_content"].contains("TODO"):
			var pos = i["comment_content"].find("TODO")
			i["type"] = "TODO"
			i["comment_content"] = i["comment_content"].replace("TODO","")
			if i["comment_content"].contains("DONE"):
				i["completed"] = true
				i["comment_content"] = i["comment_content"].replace("DONE","")
			if i["comment_content"].find(":",pos) != -1:
				if i["comment_content"].find(":",pos) - pos > 1:
					continue
				i["comment_content"] = i["comment_content"].erase(i["comment_content"].find(":",pos))
			else:
				i["completed"] = false
		else:
			i["type"] = "Unclassified"

func prioritise(comments : Array):
	for i in comments:
		if i["comment_content"].contains("CRITICAL"):
			i["comment_content"] = i["comment_content"].replace("CRITICAL","")
			i["comment_content"] = i["comment_content"].replace("WARNING","")
			i["priority"] = "Critical"
		elif i["comment_content"].contains("WARNING"):
			i["comment_content"] = i["comment_content"].replace("WARNING","")
			i["priority"] = "Normal"
		else:
			i["priority"] = "None"

func urgency(comments : Array):
	for i in comments:
		i["urgency"] = i["comment_content"].count("#")
		for n in i["urgency"]:
			i["comment_content"] = i["comment_content"].erase(0,1)

func topics(comments : Array):
	for i in comments:
		if not i["comment_content"].contains("TOPIC="):
			continue
		var sep : Array = i["comment_content"].split("TOPIC=",true,1)
		var topic = sep[1].split(" ",true, 1)[0]
		i["comment_content"] = "".join([sep[0],sep[1].replace(topic,"")])
		i["topic"] = topic

func default_filter() -> Dictionary:
	const layout : Dictionary = {
	"comments" : [],
	"todo" : [],
	"crit" : [],
	"norm" : [],
	"not" : []
	}

	var top : Dictionary[String,Dictionary] = {
		"general" : layout.duplicate_deep() 
	}

	for i in all_comements:
		if not i.has("topic"):
			top["general"]["comments"].append(i)
			continue
		
		if not top.has(i["topic"]):
			top[i["topic"]] = layout.duplicate_deep()
		
		top[i["topic"]]["comments"].append(i)
	
	for i in top:
		for c in top[i]["comments"]:
			if not c.has("type"):
				print(c)
				continue
			match c["type"]:
				"NOTE":
					top[i]["not"].append(c)
				"TODO" when c["priority"] == "None":
					top[i]["todo"].append(c)
				"TODO" when c["priority"] == "Critical":
					top[i]["crit"].append(c)
				"TODO" when c["priority"] == "Normal":
					top[i]["norm"].append(c)
	return top

func get_md_string() -> String:
	var comments : Dictionary[String,Dictionary] = default_filter()
	var file_string : String = ""

	for i in comments:
		file_string += "# %s \n" % [i.capitalize()]
		if comments[i]["not"]:
			file_string += "## Notes:\n"
			for c in comments[i]["not"]:
				file_string += add_md_comment(c)
		if comments[i]["todo"] or comments[i]["norm"] or comments[i]["crit"]:
			file_string += "## Todo's\n"
			for c in comments[i]["todo"]:
				file_string += add_md_comment(c)
			if comments[i]["norm"]:
				file_string += "### Normal\n"
				for c in comments[i]["norm"]:
					file_string += add_md_comment(c)

			if comments[i]["crit"]: 
				file_string += "### Critical\n"
				for c in comments[i]["crit"]:
					file_string += add_md_comment(c)

	return file_string

func create_md(at : String):
	var md = FileAccess.open(at,FileAccess.WRITE)

	if not md:
		if Engine.is_editor_hint():
			var dialog : AcceptDialog = AcceptDialog.new()
			dialog.get_label().text = "Failed to save .md file\nError: " + error_string(FileAccess.get_open_error()) + "\nPath:" + at
			EditorInterface.popup_dialog_centered_ratio(dialog,0.3)
			return
	md.store_string(get_md_string())
	md.close()
	if not Engine.is_editor_hint():
		return
	EditorInterface.get_script_editor()
	EditorInterface.get_script_editor().reload_open_files()

func add_md_comment(comment : Dictionary ) -> String:
	var code : String = ""
	if comment["includes_code"]:
		code = "```" + "".join(comment["included_code"].map(func(i): return i + "\n")) + "```\n"
		print(code)
	
	if comment["type"] == "NOTE":
		return "- " +comment["comment_content"] + " (" + comment["path"] + " at line: " + str(comment["comment_line"] + 1) + ")" + "\n" + code 

	if comment["completed"]:
		return "- [x] " +comment["comment_content"] + " (" + comment["path"]  + " at line: " + str(comment["comment_line"] + 1) + ")" + "\n" + code
	else:
		return "- [ ] " +comment["comment_content"] + " (" + comment["path"]  + " at line: " + str(comment["comment_line"] + 1) + ")" + "\n" + code
	return "" 
