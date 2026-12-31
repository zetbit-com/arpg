extends Node
## Where saves go. A second copy of the game on the same PC (play_second_player.bat)
## uses its own files, so two heroes do not overwrite each other.

func is_second() -> bool:
	return "--second" in OS.get_cmdline_user_args()


func path(file: String) -> String:
	return "user://" + ("second_" if is_second() else "") + file
