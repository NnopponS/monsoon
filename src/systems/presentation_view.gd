extends RefCounted
## Menu-specific, reversible 2D sizing, measured in logical display pixels.
## Instantiate once in the root controller. Call present before building each
## modal; pass false for the world/cutscenes to keep their original projection.
## Does not change user settings, project defaults, cameras, or input mappings.
var _window:Window
var _previous_size:=Vector2i.ZERO
var _previous_aspect:=Window.CONTENT_SCALE_ASPECT_KEEP
var _desktop:=Vector2i(1280,720)
var _live:=false
var _adjusting:=false

static func logical_size(space:Vector2i, desktop:Vector2i=Vector2i(1280,720))->Vector2i:
	if space.x<=0 or space.y<=0:return desktop
	var zoom:=maxf(1.0,minf(float(space.x)/float(maxi(1,desktop.x)),float(space.y)/float(maxi(1,desktop.y))))
	return Vector2i(maxi(1,roundi(space.x/zoom)),maxi(1,roundi(space.y/zoom)))

func present(win:Window, enabled:bool)->void:
	if _window!=win:release()
	if not enabled:
		release()
		return
	if not is_instance_valid(win):return
	if not _live:
		_window=win
		_previous_size=win.content_scale_size
		_previous_aspect=win.content_scale_aspect
		_desktop=Vector2i(maxi(1,_previous_size.x),maxi(1,_previous_size.y)) if _previous_size!=Vector2i.ZERO else Vector2i(1280,720)
		_live=true
		win.size_changed.connect(_resize)
	_resize()

func _resize()->void:
	if not _live or _adjusting or not is_instance_valid(_window):return
	var space:=_window.size
	if space.x<=0 or space.y<=0:return # A minimized window has no target.
	if OS.has_feature("web"):
		var doc=JavaScriptBridge.get_interface("document")
		if doc!=null:
			var canvas=doc.getElementById("canvas")
			if canvas!=null and int(canvas.clientWidth)>0 and int(canvas.clientHeight)>0:
				# Browser backing pixels may be double/triple CSS pixels on phones.
				space=Vector2i(int(canvas.clientWidth),int(canvas.clientHeight))
	var size_2d:=logical_size(space,_desktop)
	_adjusting=true
	if _window.content_scale_aspect!=Window.CONTENT_SCALE_ASPECT_EXPAND:
		_window.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	if _window.content_scale_size!=size_2d:_window.content_scale_size=size_2d
	_adjusting=false

func release()->void:
	if not _live:return
	_live=false
	if is_instance_valid(_window):
		if _window.size_changed.is_connected(_resize):_window.size_changed.disconnect(_resize)
		_window.content_scale_size=_previous_size
		_window.content_scale_aspect=_previous_aspect
	_window=null
