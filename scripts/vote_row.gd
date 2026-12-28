class_name VoteRow
extends VBoxContainer
## Bảng chọn độ khó: ở menu là chọn cho mình, ở phòng chờ là bỏ phiếu.
var _btn: Array[Button] = []
var _note := UI.label("", 15, UI.DIM)

func _ready() -> void:
	add_theme_constant_override("separation", 5)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_note)
	for d in 3:
		var b := UI.button("")
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			Net.pick_vote(d)
			Sfx.play("vote")
			_show())
		row.add_child(b)
		_btn.append(b)
	Net.roster_changed.connect(_show)
	_show()

func _show() -> void:
	var many := Net.mode != Net.OFF and not Net.solo
	var n := Net.votes()
	var win := Net.elected() if many else Net.my_vote
	for d in 3:
		var mine := d == Net.my_vote
		_btn[d].text = Tuning.DIFFS[d] + ("   %d phiếu" % n[d] if many else "")
		_btn[d].add_theme_stylebox_override("normal", UI.box(UI.PANEL.lightened(0.08) if mine else UI.PANEL, [UI.GREEN, UI.HOT, UI.RED][d] if mine else UI.LINE, 3 if mine else 2, 9))
	_note.text = ("Sẽ chơi: %s. Hòa phiếu lấy mức thấp hơn. " % Tuning.DIFFS[win] if many else "") + ("" if many else "Độ khó %s. " % Tuning.DIFFS[win]) + Tuning.DIFF_TEXT[win]
