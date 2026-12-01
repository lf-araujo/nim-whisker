import std/unittest
import ../src/whisker/calc

suite "calculate":
  test "basic arithmetic":
    check calculate("2*5") == "10"
    check calculate("5/12") == "0.4166666667"
    check calculate("1 + 2 * 3") == "7"
    check calculate("(1+2)*3") == "9"
    check calculate("10 - 4 - 3") == "3"
    check calculate("2^3^2") == "512"
    check calculate("2**10") == "1024"
    check calculate("7 % 3") == "1"
    check calculate("-3 + 5") == "2"
    check calculate("0.1+0.2") == "0.3"
    check calculate("3 x 4") == "12"
    check calculate("6÷4") == "1.5"
    check calculate("2×3") == "6"
    check calculate("1/3*3") == "1"
  test "large and small numbers":
    check calculate("1e3") == ""
    check calculate("2^40") == "1099511627776"
    check calculate("2^80") == "1.208925820e+24"
    check calculate("1/3000000") == "3.333333333e-07"
  test "not calculations":
    for text in ["", "5", "-5", "(5)", "2*", "*2", "firefox", "7-zip",
        "x2", "2x", "1/0", "5%0", "(1+2", "1+2)", "1..2+3", "2 3"]:
      check calculate(text) == ""

suite "looksLikeMath":
  test "partial expressions":
    for text in ["2*", "(3+", "5/", "2*5"]:
      check looksLikeMath(text)
    for text in ["", "5", "firefox", "7-zip", "*"]:
      check not looksLikeMath(text)
