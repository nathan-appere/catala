# This is a template file following the expected interface and
# declarations to implement the corresponding Catala module.
#
# You should replace all `raise "Not implemented"` place-holders with your
# implementation and rename it to remove the ".template" suffix.

require_relative 'catala_runtime'


def of_ymd(pos, dyear, dmonth, dday)
    pos__1 = SourcePosition.new("stdlib/date_internal.catala_en", 4, 13, 4, 19, [])
    raise CatalaRuntime::Impossible
    return of_ymd__1

def to_ymd(d)
    pos = SourcePosition.new("stdlib/date_internal.catala_en", 12, 13, 12, 19, [])
    raise CatalaRuntime::Impossible
    return to_ymd__1

def last_day_of_month(d)
    pos = SourcePosition.new("stdlib/date_internal.catala_en", 16, 13, 16, 30, [])
    raise CatalaRuntime::Impossible
    return last_day_of_month__1

def add_rounded_down(d, dur)
    pos = SourcePosition.new("stdlib/date_internal.catala_en", 20, 13, 20, 29, [])
    raise CatalaRuntime::Impossible
    return add_rounded_down__1

def add_rounded_up(d, dur)
    pos = SourcePosition.new("stdlib/date_internal.catala_en", 26, 13, 26, 27, [])
    raise CatalaRuntime::Impossible
    return add_rounded_up__1
