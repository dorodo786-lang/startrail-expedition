extends RefCounted

# Fixed TEST content only. Replace this provider when the production dialogue method is chosen.
# The result screen consumes speaker/text rows and does not own dialogue generation.
static func lines_for(event: Dictionary) -> Array:
	return event.dialogue.duplicate(true)
