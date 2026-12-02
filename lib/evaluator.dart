import 'dart:math' as math;

class Evaluator {
  static String evaluate(String expr, {bool isDeg = true}) {
    if (expr.trim().isEmpty) return '';
    try {
      final normalized = _normalize(expr);
      if (normalized.isEmpty) return '';
      // Do not produce a partial error while the user ended on a binary op.
      if (_endsWithTrailingOperator(normalized)) return '';

      final balanced = _closeUnmatchedParens(normalized);
      final tokens = _tokenize(balanced);
      if (tokens.isEmpty) return '';

      final parser = _Parser(tokens, isDeg: isDeg);
      final result = parser.parse();
      if (!parser.atEnd) return 'Error';
      if (result.isNaN || result.isInfinite) return 'Error';
      return formatNumber(result);
    } catch (_) {
      return 'Error';
    }
  }

  static bool _endsWithTrailingOperator(String s) {
    if (s.isEmpty) return false;
    const trailingOps = {'+', '-', '*', '/', '^', 'E', 'ʸ√', 'log_'};
    for (final op in trailingOps) {
      if (s.endsWith(op)) return true;
    }
    return s.endsWith('(');
  }

  static String _normalize(String expr) {
    return expr
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('−', '-')
        .replaceAll(',', '')
        .replaceAll(' ', '');
  }

  static String _closeUnmatchedParens(String s) {
    var open = 0;
    for (var i = 0; i < s.length; i++) {
      if (s[i] == '(') open++;
      if (s[i] == ')' && open > 0) open--;
    }
    return open > 0 ? '$s${')' * open}' : s;
  }

  static String formatNumber(double value) {
    if (value == 0 || value.abs() < 1e-13) return '0';
    if (value.abs() >= 1e12 || (value.abs() < 1e-7 && value != 0)) {
      return value
          .toStringAsExponential(6)
          .replaceFirst(RegExp(r'\.?0+e'), 'e')
          .replaceAll('e+', 'E')
          .replaceAll('e', 'E');
    }
    var fixed = value.toStringAsFixed(10);
    fixed = fixed.replaceFirst(RegExp(r'\.?0+$'), '');
    if (fixed == '-0') return '0';
    if (fixed.length > 14) {
      return value
          .toStringAsPrecision(9)
          .replaceFirst(RegExp(r'\.?0+e'), 'e')
          .replaceAll('e+', 'E')
          .replaceAll('e', 'E');
    }
    return fixed;
  }

  /// Inserts locale-style thousands commas into numbers inside [expr] while
  /// leaving decimal fractions, scientific notation, and operators untouched.
  static String formatDisplay(String expr, {bool thousands = true}) {
    if (!thousands || expr.isEmpty) return expr;
    return expr.replaceAllMapped(
      RegExp(r'(?<![.\w])(\d+)(?:\.(\d*))?'),
      (m) {
        final intPart = m.group(1)!;
        final fracPart = m.group(2);
        // Avoid formatting digits right after an exponent 'E' / 'E+' / 'E-'
        if (m.start > 0 && expr[m.start - 1] == 'E') {
          return m.group(0)!;
        }
        if (m.start >= 2 &&
            expr[m.start - 2] == 'E' &&
            (expr[m.start - 1] == '-' ||
                expr[m.start - 1] == '−' ||
                expr[m.start - 1] == '+')) {
          return m.group(0)!;
        }
        final withCommas = _addCommas(intPart);
        return fracPart != null ? '$withCommas.$fracPart' : withCommas;
      },
    );
  }

  static String _addCommas(String digits) {
    if (digits.length <= 3) return digits;
    final buf = StringBuffer();
    var count = 0;
    for (var i = digits.length - 1; i >= 0; i--) {
      buf.write(digits[i]);
      count++;
      if (count % 3 == 0 && i > 0) {
        buf.write(',');
      }
    }
    return buf.toString().split('').reversed.join();
  }

  static List<_Token> _tokenize(String s) {
    final tokens = <_Token>[];
    var i = 0;
    const funcs = [
      'asinh',
      'acosh',
      'atanh',
      'sinh',
      'cosh',
      'tanh',
      'asin',
      'acos',
      'atan',
      'sin',
      'cos',
      'tan',
      'log2',
      'log_',
      'log',
      'ln',
      '³√',
      '√',
    ];

    while (i < s.length) {
      final ch = s[i];

      // Scientific notation 'E' after a number/value, e.g. 2E3 or 2E-3
      if (ch == 'E') {
        tokens.add(const _Token(_TokType.sciE, 'E'));
        i++;
        continue;
      }

      // Multi-char 'ʸ√' infix root operator
      if (s.startsWith('ʸ√', i)) {
        tokens.add(const _Token(_TokType.op, 'ʸ√'));
        i += 2;
        continue;
      }

      // Functions
      String? matchedFn;
      for (final fn in funcs) {
        if (s.startsWith(fn, i)) {
          matchedFn = fn;
          break;
        }
      }
      if (matchedFn != null) {
        if (matchedFn == 'log_') {
          tokens.add(const _Token(_TokType.op, 'log_'));
        } else {
          tokens.add(_Token(_TokType.func, matchedFn));
        }
        i += matchedFn.length;
        continue;
      }

      // Number literal
      if (_isDigit(ch) || ch == '.') {
        final start = i;
        var hasDot = false;
        while (i < s.length && (_isDigit(s[i]) || (s[i] == '.' && !hasDot))) {
          if (s[i] == '.') hasDot = true;
          i++;
        }
        final raw = s.substring(start, i);
        if (raw == '.') throw const FormatException('Lone dot');
        tokens.add(_Token(_TokType.number, raw));
        continue;
      }

      // Constants
      if (ch == 'π' || ch == 'e') {
        tokens.add(_Token(_TokType.constant, ch));
        i++;
        continue;
      }

      if (ch == '(') {
        tokens.add(const _Token(_TokType.lparen, '('));
        i++;
        continue;
      }
      if (ch == ')') {
        tokens.add(const _Token(_TokType.rparen, ')'));
        i++;
        continue;
      }
      if (ch == '%' || ch == '!') {
        tokens.add(_Token(_TokType.postfix, ch));
        i++;
        continue;
      }
      if (ch == '+' || ch == '-' || ch == '*' || ch == '/' || ch == '^') {
        tokens.add(_Token(_TokType.op, ch));
        i++;
        continue;
      }

      throw FormatException('Unexpected char: $ch');
    }
    return tokens;
  }

  static bool _isDigit(String c) {
    final code = c.codeUnitAt(0);
    return code >= 48 && code <= 57;
  }
}

enum _TokType { number, constant, func, op, postfix, lparen, rparen, sciE }

class _Token {
  const _Token(this.type, this.text);
  final _TokType type;
  final String text;
}

class _Parser {
  _Parser(this.tokens, {required this.isDeg});

  final List<_Token> tokens;
  final bool isDeg;
  int _pos = 0;

  bool get atEnd => _pos >= tokens.length;
  _Token? get _peek => _pos < tokens.length ? tokens[_pos] : null;

  double parse() => _addSub();

  double _addSub() {
    var left = _mulDiv();
    while (!atEnd && (_peek!.text == '+' || _peek!.text == '-')) {
      final op = tokens[_pos++].text;
      final right = _mulDiv();
      left = op == '+' ? left + right : left - right;
    }
    return left;
  }

  double _mulDiv() {
    var left = _unary();
    while (!atEnd) {
      final next = _peek!;
      if (next.text == '*' || next.text == '/') {
        _pos++;
        final right = _unary();
        if (next.text == '/') {
          if (right == 0) return double.nan;
          left = left / right;
        } else {
          left = left * right;
        }
      } else if (_startsImplicitMul(next)) {
        final right = _unary();
        left = left * right;
      } else {
        break;
      }
    }
    return left;
  }

  bool _startsImplicitMul(_Token tok) {
    return tok.type == _TokType.lparen ||
        tok.type == _TokType.constant ||
        tok.type == _TokType.func ||
        tok.type == _TokType.number;
  }

  double _unary() {
    if (!atEnd && _peek!.type == _TokType.op &&
        (_peek!.text == '-' || _peek!.text == '+')) {
      final op = tokens[_pos++].text;
      final val = _unary();
      return op == '-' ? -val : val;
    }
    return _power();
  }

  double _power() {
    var base = _sciNotation();
    if (!atEnd && _peek!.type == _TokType.op) {
      final op = _peek!.text;
      if (op == '^') {
        _pos++;
        final exp = _unary();
        return math.pow(base, exp).toDouble();
      }
      if (op == 'ʸ√') {
        _pos++;
        final root = _unary();
        if (root == 0) return double.nan;
        if (base < 0 && root % 2 != 0 && root % 1 == 0) {
          return -math.pow(-base, 1.0 / root).toDouble();
        }
        return math.pow(base, 1.0 / root).toDouble();
      }
      if (op == 'log_') {
        _pos++;
        final logBase = _unary();
        if (base <= 0 || logBase <= 0 || logBase == 1) return double.nan;
        return math.log(base) / math.log(logBase);
      }
    }
    return base;
  }

  double _sciNotation() {
    var val = _postfix();
    while (!atEnd && _peek!.type == _TokType.sciE) {
      _pos++;
      final exp = _unary();
      val = val * math.pow(10, exp).toDouble();
    }
    return val;
  }

  double _postfix() {
    var val = _primary();
    while (!atEnd && _peek!.type == _TokType.postfix) {
      final op = tokens[_pos++].text;
      if (op == '%') {
        val = val / 100.0;
      } else if (op == '!') {
        val = _factorial(val);
      }
    }
    return val;
  }

  double _primary() {
    if (atEnd) throw const FormatException('Unexpected end of input');
    final tok = tokens[_pos++];

    if (tok.type == _TokType.number) {
      return double.parse(tok.text);
    }
    if (tok.type == _TokType.constant) {
      return tok.text == 'π' ? math.pi : math.e;
    }
    if (tok.type == _TokType.lparen) {
      final val = _addSub();
      if (!atEnd && _peek!.type == _TokType.rparen) {
        _pos++;
      }
      return val;
    }
    if (tok.type == _TokType.func) {
      final arg = !atEnd && _peek!.type == _TokType.lparen
          ? _primary()
          : _unary();
      return _applyFunc(tok.text, arg);
    }

    throw FormatException('Unexpected token: ${tok.text}');
  }

  double _applyFunc(String fn, double x) {
    final rad = isDeg ? x * math.pi / 180.0 : x;
    switch (fn) {
      case 'sin':
        final v = math.sin(rad);
        return v.abs() < 1e-14 ? 0 : v;
      case 'cos':
        final v = math.cos(rad);
        return v.abs() < 1e-14 ? 0 : v;
      case 'tan':
        final c = math.cos(rad);
        if (c.abs() < 1e-12) return double.nan;
        final v = math.tan(rad);
        return v.abs() < 1e-14 ? 0 : v;
      case 'asin':
        if (x < -1 || x > 1) return double.nan;
        final r = math.asin(x);
        return isDeg ? r * 180.0 / math.pi : r;
      case 'acos':
        if (x < -1 || x > 1) return double.nan;
        final r = math.acos(x);
        return isDeg ? r * 180.0 / math.pi : r;
      case 'atan':
        final r = math.atan(x);
        return isDeg ? r * 180.0 / math.pi : r;
      case 'sinh':
        return (math.exp(x) - math.exp(-x)) / 2.0;
      case 'cosh':
        return (math.exp(x) + math.exp(-x)) / 2.0;
      case 'tanh':
        if (x > 20) return 1.0;
        if (x < -20) return -1.0;
        final ep = math.exp(x);
        final em = math.exp(-x);
        return (ep - em) / (ep + em);
      case 'asinh':
        if (x == 0) return 0.0;
        final ax = x.abs();
        final mag = ax > 1e150
            ? math.log(2) + math.log(ax)
            : math.log(ax + math.sqrt(ax * ax + 1));
        return x < 0 ? -mag : mag;
      case 'acosh':
        if (x < 1) return double.nan;
        if (x > 1e150) return math.log(2) + math.log(x);
        return math.log(x + math.sqrt(x * x - 1));
      case 'atanh':
        if (x <= -1 || x >= 1) return double.nan;
        return 0.5 * math.log((1 + x) / (1 - x));
      case '√':
        if (x < 0) return double.nan;
        return math.sqrt(x);
      case '³√':
        return x < 0
            ? -math.pow(-x, 1.0 / 3.0).toDouble()
            : math.pow(x, 1.0 / 3.0).toDouble();
      case 'ln':
        if (x <= 0) return double.nan;
        return math.log(x);
      case 'log':
        if (x <= 0) return double.nan;
        return math.log(x) / math.ln10;
      case 'log2':
        if (x <= 0) return double.nan;
        return math.log(x) / math.ln2;
      default:
        return double.nan;
    }
  }

  double _factorial(double x) {
    if (x < 0 || x % 1 != 0 || x > 170) return double.nan;
    final n = x.toInt();
    var res = 1.0;
    for (var i = 2; i <= n; i++) {
      res *= i;
    }
    return res;
  }
}
