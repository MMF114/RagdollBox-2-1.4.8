class_name NetBreakable
extends NetBody


func release() -> void :
	if is_instance_valid(node) and node is MapBreakable and not Net.catching_up():
		(node as MapBreakable).shatter_remote()
	super ()
