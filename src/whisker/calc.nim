## Quick calculations in the search entry: "2*5", "5/12", "(1+2)^3".
##
## `calculate` answers only for text that is clearly arithmetic: digits,
## operators, parentheses and spaces, with at least one binary operator.
## Anything else (an application name, an unfinished "2*") gives no
## result, so ordinary searches are never taken over.

import std/[math, strutils]

type
  Parser = object
    text: string
    pos: int
    operators: int ## Binary operators seen; a lone number is no calculation.

  CalcError = object of CatchableError

const
  allowed = {'0' .. '9', '.', '+', '-', '*', '/', '%', '^', '(', ')', ' ',
      'x', 'X'}

proc fail() {.noreturn.} =
  raise newException(CalcError, "")

proc skipSpaces(p: var Parser) =
  while p.pos < p.text.len and p.text[p.pos] == ' ':
    inc p.pos

proc peek(p: var Parser): char =
  p.skipSpaces()
  if p.pos < p.text.len: p.text[p.pos] else: '\0'

proc expression(p: var Parser): float

proc number(p: var Parser): float =
  let start = p.pos
  while p.pos < p.text.len and p.text[p.pos] in {'0' .. '9', '.'}:
    inc p.pos
  let digits = p.text[start ..< p.pos]
  if digits.len == 0 or digits == "." or digits.count('.') > 1:
    fail()
  try:
    result = parseFloat(digits)
  except ValueError:
    fail()

proc primary(p: var Parser): float =
  case p.peek()
  of '(':
    inc p.pos
    result = p.expression()
    if p.peek() != ')':
      fail()
    inc p.pos
  of '-':
    inc p.pos
    result = -p.primary()
  of '+':
    inc p.pos
    result = p.primary()
  else:
    result = p.number()

proc power(p: var Parser): float =
  ## Right-associative: 2^3^2 is 2^9.
  result = p.primary()
  if p.peek() == '^':
    inc p.pos
    inc p.operators
    result = pow(result, p.power())
  elif p.peek() == '*' and p.pos + 1 < p.text.len and
      p.text[p.pos + 1] == '*':
    p.pos += 2
    inc p.operators
    result = pow(result, p.power())

proc term(p: var Parser): float =
  result = p.power()
  while true:
    let op = p.peek()
    if op notin {'*', '/', '%', 'x', 'X'}:
      break
    inc p.pos
    inc p.operators
    let right = p.power()
    case op
    of '/':
      if right == 0: fail()
      result = result / right
    of '%':
      if right == 0: fail()
      result = result mod right
    else:
      result = result * right

proc expression(p: var Parser): float =
  result = p.term()
  while true:
    let op = p.peek()
    if op notin {'+', '-'}:
      break
    inc p.pos
    inc p.operators
    let right = p.term()
    result = if op == '+': result + right else: result - right

proc format(value: float): string =
  ## Whole numbers without a decimal point, others to 10 significant digits.
  if value == round(value) and abs(value) < 1e15:
    result = $int64(value)
  else:
    result = formatFloat(value, ffDefault, 10)
    if 'e' notin result and '.' in result:
      result = result.strip(leading = false, chars = {'0'})
      result = result.strip(leading = false, chars = {'.'})
  if result == "-0":
    result = "0"

proc calculate*(text: string): string =
  ## The result of `text` as an arithmetic expression, or "" if it is not one.
  ## "×" and "÷" are accepted as well as "*", "x" and "/"; "^" or "**" is a
  ## power, "%" the remainder.
  var source = text.strip().multiReplace(("×", "*"), ("÷", "/"))
  if source.len == 0 or not source.allCharsInSet(allowed) or
      source.find({'0' .. '9'}) < 0:
    return ""
  # "x" only multiplies between numbers; "x2" alone is not a calculation.
  if source[0] in {'x', 'X'} or source[^1] in {'x', 'X'}:
    return ""
  var p = Parser(text: source)
  try:
    let value = p.expression()
    if p.peek() != '\0' or p.operators == 0 or value.classify in
        {fcNan, fcInf, fcNegInf}:
      return ""
    result = format(value)
  except CalcError:
    result = ""

proc looksLikeMath*(text: string): bool =
  ## True while `text` is arithmetic being typed ("2*", "(3+"), even before
  ## it can be calculated: digits, operators and parentheses only, with at
  ## least one digit and one operator.
  let source = text.strip()
  source.len > 0 and
    source.allCharsInSet({'0' .. '9', '.', '+', '-', '*', '/', '%', '^',
        '(', ')', ' '}) and
    source.find({'0' .. '9'}) >= 0 and
    source.find({'+', '-', '*', '/', '%', '^'}) >= 0
