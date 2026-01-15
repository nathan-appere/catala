# The Ruby bindings for the functions used in the generated Catala code
# This file should be in sync with compiler/runtime.{ml, mli} !

require 'bigdecimal'
require 'date'

module CatalaRuntime
  # ==========
  # Exceptions
  # ==========

  class SourcePosition
    attr_reader :filename, :start_line, :start_column, :end_line, :end_column, :law_headings

    def initialize(filename, start_line, start_column, end_line, end_column, law_headings)
      @filename = filename
      @start_line = start_line
      @start_column = start_column
      @end_line = end_line
      @end_column = end_column
      @law_headings = law_headings
    end

    def to_s
      "#{@filename}:#{@start_line}.#{@start_column}-#{@end_line}.#{@end_column}"
    end

    def ==(other)
      other.is_a?(SourcePosition) &&
        @filename == other.filename &&
        @start_line == other.start_line &&
        @start_column == other.start_column &&
        @end_line == other.end_line &&
        @end_column == other.end_column
    end
  end

  class CatalaError < StandardError
    attr_reader :message, :source_positions

    def initialize(message, source_positions)
      @message = message
      @source_positions = source_positions
      super(format_error)
    end

    private

    def format_error
      "[ERROR] At #{@source_positions.map(&:to_s).join(', ')}: #{@message}"
    end
  end

  class AssertionFailed < CatalaError
    def initialize(source_position)
      super("this assertion doesn't hold", [source_position])
    end
  end

  class NoValue < CatalaError
    def initialize(source_position)
      super("no computation with valid conditions found", [source_position])
    end
  end

  class Conflict < CatalaError
    def initialize(positions)
      super("two or more concurring valid computations", positions)
    end
  end

  class DivisionByZero < CatalaError
    def initialize(source_position)
      super("division by zero", [source_position])
    end
  end

  class ListEmpty < CatalaError
    def initialize(source_position)
      super("the list was empty", [source_position])
    end
  end

  class NotSameLength < CatalaError
    def initialize(source_position)
      super("traversing multiple lists of different lengths", [source_position])
    end
  end

  class InvalidDate < CatalaError
    def initialize(source_position = nil)
      super("the provided numbers do not correspond to a valid date", 
            source_position ? [source_position] : [])
    end
  end

  class UncomparableDurations < CatalaError
    def initialize(source_position = nil)
      super("comparing durations in different units (e.g. months vs. days)", 
            source_position ? [source_position] : [])
    end
  end

  class AmbiguousDateRounding < CatalaError
    def initialize(source_position = nil)
      super("ambiguous date computation, and rounding mode was not specified", 
            source_position ? [source_position] : [])
    end
  end

  class IndivisibleDurations < CatalaError
    def initialize(source_position = nil)
      super("dividing durations that are not in days", 
            source_position ? [source_position] : [])
    end
  end

  class Impossible < CatalaError
    def initialize(source_position)
      super("\"impossible\" computation reached", [source_position])
    end
  end

  # ============
  # Type classes
  # ============

  class Integer
    attr_reader :value

    def initialize(value)
      case value
      when Numeric
        @value = value.to_i
      when String
        @value = value.to_i
      when Decimal
        @value = (value.value.numerator / value.value.denominator).to_i
      else
        @value = value.to_i
      end
    end

    def +(other)
      Integer.new(@value + other.value)
    end

    def -(other)
      Integer.new(@value - other.value)
    end

    def *(other)
      Integer.new(@value * other.value)
    end

    def /(other)
      Decimal.new(@value) / Decimal.new(other.value)
    end

    def -@
      Integer.new(-@value)
    end

    def <(other)
      @value < other.value
    end

    def <=(other)
      @value <= other.value
    end

    def >(other)
      @value > other.value
    end

    def >=(other)
      @value >= other.value
    end

    def ==(other)
      other.is_a?(Integer) && @value == other.value
    end

    def !=(other)
      !self.==(other)
    end

    def to_s
      @value.to_s
    end

    def inspect
      "Integer(#{@value.inspect})"
    end
  end

  class Decimal
    attr_reader :value

    def initialize(value)
      case value
      when BigDecimal
        @value = Rational(value)
      when Rational
        @value = value
      when Integer
        @value = Rational(value.value)
      when Numeric, String
        @value = Rational(value)
      else
        @value = Rational(value)
      end
    end

    def +(other)
      Decimal.new(@value + other.value)
    end

    def -(other)
      Decimal.new(@value - other.value)
    end

    def *(other)
      Decimal.new(@value * other.value)
    end

    def /(other)
      Decimal.new(@value / other.value)
    end

    def -@
      Decimal.new(-@value)
    end

    def <(other)
      @value < other.value
    end

    def <=(other)
      @value <= other.value
    end

    def >(other)
      @value > other.value
    end

    def >=(other)
      @value >= other.value
    end

    def ==(other)
      other.is_a?(Decimal) && @value == other.value
    end

    def !=(other)
      !self.==(other)
    end

    def to_s
      BigDecimal(@value, 10).to_s
    end

    def inspect
      "Decimal(#{@value.inspect})"
    end
  end

  class Money
    attr_reader :value

    def initialize(value)
      @value = value.is_a?(Integer) ? value : Integer.new(value)
    end

    def +(other)
      Money.new(@value + other.value)
    end

    def -(other)
      Money.new(@value - other.value)
    end

    def *(other)
      case other
      when Integer
        rat_result = decimal_of_integer(@value) * Decimal.new(other.value)
        Money.new(round_decimal(rat_result))
      when Decimal
        rat_result = decimal_of_integer(@value) * other
        Money.new(round_decimal(rat_result))
      else
        raise ArgumentError, "Can't multiply money by #{other.class}"
      end
    end

    def /(other)
      case other
      when Money
        @value / other.value
      when Integer, Decimal
        self * (Decimal.new(1) / Decimal.new(other.value))
      else
        raise ArgumentError, "Can't divide money by #{other.class}"
      end
    end

    def -@
      Money.new(-@value)
    end

    def <(other)
      @value < other.value
    end

    def <=(other)
      @value <= other.value
    end

    def >(other)
      @value > other.value
    end

    def >=(other)
      @value >= other.value
    end

    def ==(other)
      other.is_a?(Money) && @value == other.value
    end

    def !=(other)
      !self.==(other)
    end

    def to_s
      "%.2f" % (@value.value / 100.0)
    end

    def inspect
      "Money(#{@value.inspect})"
    end

    private

    def round_decimal(decimal)
      Integer.new(CatalaRuntime.round_decimal(decimal).value)
    end
  end

  class DateValue
    attr_reader :year, :month, :day

    def initialize(year, month, day)
      @year = year
      @month = month
      @day = day
      
      # Validate date
      begin
        Date.new(year, month, day)
      rescue ArgumentError
        raise InvalidDate.new
      end
    end

    def +(period)
      new_date = Date.new(@year, @month, @day)
      new_date = new_date >> (period.years * 12 + period.months)
      new_date = new_date + period.days
      DateValue.new(new_date.year, new_date.month, new_date.day)
    end

    def -(other)
      case other
      when DateValue
        date1 = Date.new(@year, @month, @day)
        date2 = Date.new(other.year, other.month, other.day)
        diff_days = (date1 - date2).to_i
        Period.new(0, 0, diff_days)
      when Period
        self + (-other)
      else
        raise ArgumentError, "Can't subtract #{other.class} from date"
      end
    end

    def ==(other)
      other.is_a?(DateValue) &&
        @year == other.year &&
        @month == other.month &&
        @day == other.day
    end

    def <(other)
      Date.new(@year, @month, @day) < Date.new(other.year, other.month, other.day)
    end

    def <=(other)
      self < other || self == other
    end

    def >(other)
      Date.new(@year, @month, @day) > Date.new(other.year, other.month, other.day)
    end

    def >=(other)
      self > other || self == other
    end

    def !=(other)
      !self.==(other)
    end

    def to_s
      "%04d-%02d-%02d" % [@year, @month, @day]
    end

    def inspect
      "Date(#{@year}, #{@month}, #{@day})"
    end
  end

  class Period
    attr_reader :years, :months, :days

    def initialize(years, months, days)
      @years = years
      @months = months
      @days = days
    end

    def +(other)
      Period.new(@years + other.years, @months + other.months, @days + other.days)
    end

    def -(other)
      Period.new(@years - other.years, @months - other.months, @days - other.days)
    end

    def /(other)
      if @years != 0 || other.years != 0 || @months != 0 || other.months != 0
        raise IndivisibleDurations.new
      else
        Decimal.new(@days) / Decimal.new(other.days)
      end
    end

    def *(other)
      Period.new(@years * other.value, @months * other.value, @days * other.value)
    end

    def -@
      Period.new(-@years, -@months, -@days)
    end

    def ==(other)
      return false unless other.is_a?(Period)
      
      if @years == other.years && @months == other.months && @days == other.days
        true
      elsif @days == 0 && other.days == 0
        @years * 12 + @months == other.years * 12 + other.months
      elsif @years == 0 && other.years == 0 && @months == 0 && other.months == 0
        @days == other.days
      else
        raise UncomparableDurations.new
      end
    end

    def !=(other)
      !self.==(other)
    end

    def <(other)
      if @days == 0 && other.days == 0
        @years * 12 + @months < other.years * 12 + other.months
      elsif @years == 0 && other.years == 0 && @months == 0 && other.months == 0
        @days < other.days
      else
        raise UncomparableDurations.new
      end
    end

    def <=(other)
      if @days == 0 && other.days == 0
        @years * 12 + @months <= other.years * 12 + other.months
      elsif @years == 0 && other.years == 0 && @months == 0 && other.months == 0
        @days <= other.days
      else
        raise UncomparableDurations.new
      end
    end

    def >(other)
      if @days == 0 && other.days == 0
        @years * 12 + @months > other.years * 12 + other.months
      elsif @years == 0 && other.years == 0 && @months == 0 && other.months == 0
        @days > other.days
      else
        raise UncomparableDurations.new
      end
    end

    def >=(other)
      if @days == 0 && other.days == 0
        @years * 12 + @months >= other.years * 12 + other.months
      elsif @years == 0 && other.years == 0 && @months == 0 && other.months == 0
        @days >= other.days
      else
        raise UncomparableDurations.new
      end
    end

    def to_s
      "P#{@years}Y#{@months}M#{@days}D"
    end

    def inspect
      "Duration(#{@years}, #{@months}, #{@days})"
    end
  end

  class Unit
    @@instance = nil

    def self.new
      @@instance ||= allocate
    end

    def ==(other)
      other.is_a?(Unit)
    end

    def !=(other)
      !self.==(other)
    end

    def to_s
      "()"
    end

    def inspect
      "Unit()"
    end
  end

  class Option
    attr_reader :value

    def initialize(value)
      @value = value
    end

    def ==(other)
      other.is_a?(Option) && @value == other.value
    end

    def to_s
      @value.nil? ? "Absent" : "Present(#{@value})"
    end

    def inspect
      "Option(#{@value.inspect})"
    end
  end

  # ============================
  # Constructors and conversions  
  # ============================

  def self.div(pos, x, y)
    begin
      x / y
    rescue ZeroDivisionError
      raise DivisionByZero.new(pos)
    end
  end

  def self.eq_duration(pos, d1, d2)
    d1 == d2
  rescue UncomparableDurations
    raise UncomparableDurations.new(pos)
  end

  def self.le_duration(pos, d1, d2)
    d1 <= d2
  rescue UncomparableDurations
    raise UncomparableDurations.new(pos)
  end

  def self.lt_duration(pos, d1, d2)
    d1 < d2
  rescue UncomparableDurations
    raise UncomparableDurations.new(pos)
  end

  def self.ge_duration(pos, d1, d2)
    d1 >= d2
  rescue UncomparableDurations
    raise UncomparableDurations.new(pos)
  end

  def self.gt_duration(pos, d1, d2)
    d1 > d2
  rescue UncomparableDurations
    raise UncomparableDurations.new(pos)
  end

  def self.round_decimal(q)
    sgn = q.value <=> 0
    qabs = q.value.abs
    n = qabs.numerator
    d = qabs.denominator
    abs_round = (2 * n + d) / (2 * d)
    Integer.new(sgn * abs_round)
  end

  # -----
  # Money
  # -----

  def self.money_of_cents_string(v)
    Money.new(Integer.new(v))
  end

  def self.money_of_units_int(v)
    Money.new(Integer.new(v) * Integer.new(100))
  end

  def self.money_of_cents_integer(v)
    Money.new(v)
  end

  def self.money_to_float(m)
    m.value.value / 100.0
  end

  def self.money_to_string(m)
    money_to_float(m).to_s
  end

  def self.money_to_cents(m)
    m.value
  end

  def self.money_round(m)
    units = Decimal.new(m.value.value) / Decimal.new(100)
    Money.new(round_decimal(units) * Integer.new(100))
  end

  def self.money_of_decimal(d)
    # Warning: rounds to the nearest cent
    Money.new(round_decimal(d * Decimal.new(100)))
  end

  def self.money_of_integer(i)
    Money.new(i * Integer.new(100))
  end

  # --------
  # Decimals
  # --------

  def self.decimal_of_string(d)
    Decimal.new(d)
  end

  def self.decimal_to_float(d)
    d.value.to_f
  end

  def self.decimal_of_float(d)
    Decimal.new(d)
  end

  def self.integer_of_decimal(d)
    Integer.new(d.value.to_i)
  end

  def self.decimal_of_integer(d)
    Decimal.new(d.value)
  end

  def self.decimal_to_string(precision, i)
    ("%.#{precision}f" % decimal_to_float(i))
  end

  def self.decimal_round(q)
    Decimal.new(round_decimal(q))
  end

  def self.decimal_of_money(m)
    Decimal.new(Rational(m.value.value, 100))
  end

  def self.integer_of_money(m)
    round_decimal(decimal_of_money(m))
  end

  # --------
  # Integers
  # --------

  def self.integer_of_string(s)
    Integer.new(s)
  end

  def self.integer_to_string(d)
    d.value.to_s
  end

  def self.integer_of_int(d)
    Integer.new(d)
  end

  def self.integer_to_int(d)
    d.value
  end

  def self.integer_exponentiation(i, e)
    Integer.new(i.value ** e)
  end

  def self.integer_log2(i)
    Math.log2(i.value).to_i
  end

  # -----
  # Dates
  # -----

  def self.day_of_month_of_date(d)
    integer_of_int(d.day)
  end

  def self.month_number_of_date(d)
    integer_of_int(d.month)
  end

  def self.year_of_date(d)
    integer_of_int(d.year)
  end

  def self.date_to_string(d)
    d.to_s
  end

  def self.add_date_duration(rounding)
    lambda do |pos, dat, dur|
      begin
        dat + dur
      rescue => e
        raise AmbiguousDateRounding.new(pos)
      end
    end
  end

  def self.sub_date_duration(rounding)
    lambda do |pos, dat, dur|
      begin
        dat - dur
      rescue => e
        raise AmbiguousDateRounding.new(pos)
      end
    end
  end

  # ---------
  # Durations
  # ---------

  def self.duration_to_years_months_days(d)
    [d.years, d.months, d.days]
  end

  def self.duration_to_string(s)
    s.to_s
  end

  # -----
  # Lists
  # -----

  def self.list_fold_left(f, init, l)
    l.reduce(init) { |acc, x| f.call(acc, x) }
  end

  def self.list_filter(f, l)
    l.select { |x| f.call(x) }
  end

  def self.list_map(f, l)
    l.map { |x| f.call(x) }
  end

  def self.list_map2(pos, f, l1, l2)
    if l1.length != l2.length
      raise NotSameLength.new(pos)
    end
    l1.zip(l2).map { |x, y| f.call(x, y) }
  end

  def self.list_reduce(f, dft, l)
    if l.empty?
      dft.call(Unit.new)
    else
      l.reduce { |acc, x| f.call(acc, x) }
    end
  end

  def self.list_length(l)
    Integer.new(l.length)
  end

  # ========
  # Defaults
  # ========

  def self.handle_exceptions(exceptions)
    active_exns = exceptions.filter_map(&:value).compact
    count = active_exns.length
    
    case count
    when 0
      Option.new(nil)
    when 1
      Option.new(active_exns.first)
    else
      raise Conflict.new(active_exns.map { |e| e[1] })
    end
  end

  class Empty < StandardError; end

  def self.no_input
    lambda do |_|
      raise Empty
    end
  end

  # This value is used for the Ruby code generation when variables
  # need to be initialized before being used in exception handling
  DEAD_VALUE = nil

  # =======
  # Logging
  # =======

  class LogEventCode
    VARIABLE_DEFINITION = 0
    BEGIN_CALL = 1
    END_CALL = 2
    DECISION_TAKEN = 3
  end

  class InputIO
    NO_INPUT = 0
    ONLY_INPUT = 1
    REENTRANT = 2
  end

  class LogIO
    attr_reader :input_io, :output_io

    def initialize(input_io, output_io)
      @input_io = input_io
      @output_io = output_io
    end
  end

  class LogEvent
    attr_reader :code, :io, :payload

    def initialize(code, io, payload)
      @code = code
      @io = io
      @payload = payload
    end
  end

  @@log = []

  def self.reset_log
    @@log = []
  end

  def self.retrieve_log
    @@log.dup
  end

  def self.log_variable_definition(headings, io, value)
    @@log << LogEvent.new(LogEventCode::VARIABLE_DEFINITION, 
                         Option.new(io), 
                         [headings, Marshal.load(Marshal.dump(value))])
    value
  end

  def self.log_begin_call(headings, f, value)
    @@log << LogEvent.new(LogEventCode::BEGIN_CALL, Option.new(nil), headings)
    f.call(value)
  end

  def self.log_end_call(headings, value)
    @@log << LogEvent.new(LogEventCode::END_CALL, Option.new(nil), headings)
    value
  end

  def self.log_decision_taken(pos, value)
    @@log << LogEvent.new(LogEventCode::DECISION_TAKEN, Option.new(nil), pos)
    value
  end
end