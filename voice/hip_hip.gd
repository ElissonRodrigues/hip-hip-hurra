class_name HipHip

static var _pattern := RegEx.create_from_string("(?i)(?<!\\p{L})h[ií]p[\\s,.!-]*h[ií]p(?!\\p{L})")


## O texto digitado contém "hip hip"?
static func matches(text: String) -> bool:
	return _pattern.search(text) != null
