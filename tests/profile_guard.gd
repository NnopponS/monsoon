extends RefCounted
## Milestone A profile isolation guard. Any test that reads or writes user://
## must call enforce() before touching the profile. It aborts the run unless
## the engine's user data directory is the throwaway one created by
## tests/run_isolated.sh, so a bare accidental run can never delete or
## overwrite a real player's save.
static func enforce(tree:SceneTree)->void:
	var user_dir:=ProjectSettings.globalize_path("user://")
	var env_ok:=OS.get_environment("MONSOON_TEST_ISOLATED")=="1"
	var path_ok:=user_dir.contains("monsoon_isolated_profile")
	if env_ok and path_ok:
		return
	printerr("PROFILE GUARD: this test writes user:// but the profile is not isolated.")
	printerr("PROFILE GUARD: user dir is %s" % user_dir)
	printerr("PROFILE GUARD: run through tests/run_isolated.sh so the real player profile is never touched.")
	tree.quit(3)
