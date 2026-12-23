// Copyright (c) 2026 yuumei-02.
// See the license file for more information.

import "dart:io";

import "lexer.dart";

void unexpected_token(Lexer lexer, Token token, List<TokenKind> expected) {
   stderr.write("${lexer.path}:${token.y}:${token.x}: error: Unexpected token \"${token.kind}\"");

   switch (expected.length) {
      case 0: stderr.write("\n");
      case 1: stderr.writeln(", expected \"${expected[0]}\"");
      case 2: stderr.writeln(", expected either \"${expected[0]}\" or \"${expected[1]}\"");

      default: {
         stderr.write(", expected ");

         for (int i = 0; i < expected.length; ++i) {
            stderr.write("\"${expected[i]}\"");

                 if (i + 2 < expected.length) stderr.write(", ");
            else if (i + 1 < expected.length) stderr.write(" or ");
         }

         stderr.write("\n");
      }
   }
}

