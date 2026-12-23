extends BetCondition
class_name SecondColumnCondition


@warning_ignore("unused_parameter")
func matches(winner: BetFieldModel, field: BetFieldModel) -> bool:
	if winner.column == Constants.BET_FIELD_COLUMN.COLUMN_2ND:
		return true

	for i in range(37):
		var bet_field_model := GameState.bet_field_models[i]

		if bet_field_model.color == winner.color \
		and bet_field_model.number == winner.number \
		and bet_field_model.column == Constants.BET_FIELD_COLUMN.COLUMN_2ND:
			return true

	return false
