# Noteffy-Addon
A notes Plugin a simple notes plugin that gathers comments and turn it into a simple **markdown** style notes.
## features: 
- Gathers comments comments from every script (.gd).
- Exports or copy as texts in markdown format.
- Move to comment line.
- Code inclusion.
## Usage:
- Use the TODO and NOTE to mark as a note optionally you can prioritize the TODOs by add WARNING or CRITICAL.
```
#NOTE Simple note
#TODO todo
#TODO WARNING todo with normal priority
#TODO CRITICAL todo with critical priority
```
- Use `Include` at the end of you comment to begin note inclusion and then add a line with `#IncludeEnd` to end the inclusion.
```
#NOTE My simple note Include
func some_function() -> Dev:
  var dev = Couter67
  return dev
#IncludeEnd
```
- Use `TOPIC=` to assing a topic to a comment.
```
#NOTE My note with topic TOPIC=random_topic
```
NOTE: the addon addons also adds some ProjectSettings check it out it might help you.
