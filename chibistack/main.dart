// Copyright (c) 2026 yuumei-02.
// See the license file for more information.

import "dart:io";

import "lexer.dart";
import "parser.dart";

void help_page() {
   stdout.write(
      "Chibistack, the compiler for the Chibistack programming language.\n"
      "\n"
      "Usage:\n"
      "   chibistack <command> <args?>\n"
      "\n"
      "Options:\n"
      "   -o   Specify the output path of the compiled output.\n"
      "   --token-dump   Tokenize the provided source file in the compile command and print the tokens.\n"
      "\n"
      "Commands:\n"
      "   compile <file>   Compile the source file located at the provided path.\n"
      "\n"
      "See \"chibistack help <command>\" for more information on a specific command.\n"
   );
}

void main(List<String> args) {
   String? command = args.length > 0 ? args[0] : null;

   switch (command) {
      case "compile": {
         bool result = compile(args.sublist(1));
         exit(result ? 1 : 0);
      }
      
      case null: help_page();

      default: {
         help_page();
         stderr.writeln("Unknown command \"$command\".");
      }
   }
   
   print("zhyivannye mira");
}

bool compile(List<String> args) {
   bool token_dump = false;
   String? output_path;
   String? path;
   
   for (int i = 0; i < args.length; ++i) {
      String arg = args[i];
      switch (arg) {
         case "-o": {
            i++;
            if (i >= args.length) {
               stderr.writeln("No output path provided for the \"-o\" flag");
               return true;
            }

            output_path = args[i];
         }

         case "--token-dump": {
            token_dump = true;
         }

         default: {
            if (path != null) {
               stderr.writeln("Compiling multiple files in one compile command is not supported.");
               return true;
            }
            
            path = arg;
         }
      }
   }

   if (path == null) {
      stderr.writeln("No source file path provided.");
      return true;
   }

   File file = File(path);
   if (!file.existsSync()) {
      stderr.writeln("The provided source file cannot be found and may not exists.");
      return true;
   }

   if (token_dump) {
      Lexer? lexer = Lexer.parse_from_file_path(path);
      if (lexer == null) return true;

      Token? token = lexer.next();
      while (token != null) {
         stdout.write("${lexer.path}:${token.y}:${token.x}: info: ${token.kind}");
         if (token.string_literal != null) {
            stdout.writeln(" (\"${token.string_literal}\")");
         } else if (token.int_literal != null) {
            stdout.writeln(" (${token.int_literal})");
         } else {
            stdout.write("\n");
         }

         token = lexer.next();
      }
      return true;
   }

   Ast? ast = Ast.parse_from_file_path(path);
   if (ast == null) return true;

   ast.dump();
   
   return false;
}

