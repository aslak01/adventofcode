## Calendar date at AoC's unlock timezone (US Eastern, UTC-5), from Unix milliseconds.

AocDate := [].{
	from_unix_millis : I128 -> { year : I64, month : I64, day : I64 }
	from_unix_millis = |millis| {
		est_millis = millis - 5 * 3_600_000
		days = est_millis.div_floor_by(86_400_000).to_i64_wrap()
		civil_from_days(days)
	}
}

# Howard Hinnant's days-since-epoch → (y, m, d) algorithm.
civil_from_days : I64 -> { year : I64, month : I64, day : I64 }
civil_from_days = |days| {
	z = days + 719_468
	era = z.div_floor_by(146_097)
	doe = z - era * 146_097
	yoe = (doe - doe.div_floor_by(1_460) + doe.div_floor_by(36_524) - doe.div_floor_by(146_096)).div_floor_by(365)
	doy = doe - (365 * yoe + yoe.div_floor_by(4) - yoe.div_floor_by(100))
	mp = (5 * doy + 2).div_floor_by(153)
	day = doy - (153 * mp + 2).div_floor_by(5) + 1
	month = if mp < 10 mp + 3 else mp - 9
	year = yoe + era * 400 + (if month <= 2 1 else 0)
	{ year, month, day }
}

# 2026-12-01T05:00:00Z is exactly midnight in UTC-5.
expect AocDate.from_unix_millis(1_796_101_200_000) == { year: 2026, month: 12, day: 1 }
expect AocDate.from_unix_millis(1_796_101_199_999) == { year: 2026, month: 11, day: 30 }
expect AocDate.from_unix_millis(0) == { year: 1969, month: 12, day: 31 }
expect AocDate.from_unix_millis(951_825_600_000) == { year: 2000, month: 2, day: 29 }
