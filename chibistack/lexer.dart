// Copyright (c) 2026 yuumei-02.
// See the license file for more information.

import "dart:io";

import "utils.dart";
import "parser.dart";
import "reporter.dart" as reporter;

enum TokenKind {
   // Operators
   Plus,
   Minus,
   IMul,
   UMul,
   IDiv,
   UDiv,

   // Literals
   IntLiteral,
   Identifier,

   // Intrinsics
   Print,

   // Keywords
   Proc,
   Begin,
   End;

   @override
   String toString() {
      switch (this) {
         case Plus:       return "Plus";
         case Minus:      return "Minus";
         case IMul:       return "IMul";
         case UMul:       return "UMul";
         case IDiv:       return "IDiv";
         case UDiv:       return "UDiv";
         case IntLiteral: return "IntLiteral";
         case Identifier: return "Identifier";
         case Print:      return "Print";
         case Proc:       return "Proc";
         case Begin:      return "Begin";
         case End:        return "End";
      }
   }
}

class Token {
   TokenKind kind;
   int x;
   int y;

   String? string_literal;
   int?    int_literal;

   Token(this.kind, this.x, this.y, { this.string_literal, this.int_literal });

   static bool is_identifier_allowed(int char) {
      return (
         (char >= 'a'.as_char() && char <= 'z'.as_char()) ||
         (char >= 'A'.as_char() && char <= 'Z'.as_char()) ||
         (char >= '0'.as_char() && char <= '9'.as_char()) ||
         (char == '_'.as_char())
      );
   }

   static bool is_int_literal_allowed(int char) {
      return char >= '0'.as_char() && char <= '9'.as_char();
   }
}

class FileContentsIterator {
   String contents;
   int x = 0;
   int y = 1;
   int z = -1;

   FileContentsIterator(this.contents);

   String? next() {
      z++;
      if (z >= contents.length) {
         return null;
      }

      if (contents[z] == '\n') {
         y += 1;
         x = 0;
      } else {
         x += 1;
      }
      
      return contents[z];
   }

   String? peek() {
      if (z + 1 < contents.length) {
         return contents[z + 1];
      } else {
         return null;
      }
   }
}

enum LexerMode {
   Trim,
   Comment,
   Identifier,
   IntLiteral;
}

class Lexer {
   String path;
   List<Token> tokens;
   int i = -1;

   Lexer._(this.path, this.tokens);

   static Lexer? parse_from_file_path(String path) {
      FileContentsIterator iterator;
      
      try {
         iterator = FileContentsIterator(File(path).readAsStringSync());
      } catch (e) {
         stderr.writeln("$e");
         return null;
      }

      List<Token> tokens = [];
      LexerMode mode = .Trim;
      bool skip = false;
      String? current;
      StringBuffer tmp_string_literal = StringBuffer();
      int          tmp_int_literal = 0;

      int saved_x = iterator.x;
      int saved_y = iterator.y;

      while (true) {
         if (skip) {
            skip = false;
         } else {
            current = iterator.next();
            if (current == null) {
               break;
            }
         }

         current!;

         switch (mode) {
            case .Trim: {
               saved_x = iterator.x;
               saved_y = iterator.y;
               
               switch (current) {
                  case '+': tokens.add(Token(.Plus,  saved_x, saved_y));
                  case '-': tokens.add(Token(.Minus, saved_x, saved_y));

                  case '/': {
                     switch (iterator.peek()) {
                        case '/': mode = .Comment;
                        default: break;
                     }
                  }
                  
                  case ' ' || '\n' || '\t': break;

                  default: {
                     if (Token.is_int_literal_allowed(current.as_char())) {
                        mode = .IntLiteral;
                        tmp_int_literal = 0;
                     } else {
                        mode = .Identifier;
                        tmp_string_literal.clear();
                     }
                     
                     skip = true;
                  }
               }
            }

            case .Comment: {
               if (current == '\n') {
                  mode = .Trim;
               }
            }

            case .Identifier: {
               tmp_string_literal.write(current);

               String? peek = iterator.peek();
               if (peek == null || !Token.is_identifier_allowed(peek.as_char())) {
                  mode = .Trim;

                  String literal = tmp_string_literal.toString();
                  switch (literal) {
                     case "imul":  tokens.add(Token(.IMul,       saved_x, saved_y));
                     case "umul":  tokens.add(Token(.UMul,       saved_x, saved_y));
                     case "idiv":  tokens.add(Token(.IDiv,       saved_x, saved_y));
                     case "udiv":  tokens.add(Token(.UDiv,       saved_x, saved_y));
                     case "print": tokens.add(Token(.Print,      saved_x, saved_y));
                     case "proc":  tokens.add(Token(.Proc,       saved_x, saved_y));
                     case "begin": tokens.add(Token(.Begin,      saved_x, saved_y));
                     case "end":   tokens.add(Token(.End,        saved_x, saved_y));
                     default:      tokens.add(Token(.Identifier, saved_x, saved_y, string_literal: literal));
                  }
               }
            }

            case .IntLiteral: {
               tmp_int_literal *= 10;
               tmp_int_literal += current.as_char() - '0'.as_char();

               String? peek = iterator.peek();
               if (peek == null || !Token.is_int_literal_allowed(peek.as_char())) {
                  mode = .Trim;
                  tokens.add(Token(.IntLiteral, saved_x, saved_y, int_literal: tmp_int_literal));
               }
            }
         }
      }

      return Lexer._(path, tokens);
   }

   Token? next() {
      i++;
      if (i < tokens.length) {
         return tokens[i];
      } else {
         return null;
      }
   }

   Token? next_and_expect(Lexer lexer, ParsingState state, List<TokenKind> expected) {
      Token? token = next();
      if (token == null) return null;

      for (TokenKind expect in expected) {
         if (token.kind == expect) {
            return token;
         }
      }

      state.enter_panic();
      reporter.unexpected_token(lexer, token, expected);
      return null;
   }
}

