# Calculator

It is a simple calculator which operates with integer binary numbers. The precision is determined by the longest operand: i.e. if the longest operand has 5 bits, the result also has 5 bits:
```
10110 * 101
01110
0010110 * 101
1101110
```

# Operations

Calculator can execute 4 basic arithmetic operations:

- Addition: `10010 + 101`
- Subtraction: `10110 - 101`
- Multiplication: `10110 * 101`
- Division with remainder: `10110 / 101` and `10110 % 101`

Also, the calculator can compare numbers with `<`, `<=`, `>` and `>=`:
```
1011010 > 10110
True
101101 <= 10110
False
```

# How to run

```
sed -nf calculator.sed
```

Also you may pass the expressions via pipes:
```
echo '110101 - 101001' | sed -nf calculator.sed
```

# Implementation

Pure sed capabilities (they are not very rich, to be honest) and regular expressions.
