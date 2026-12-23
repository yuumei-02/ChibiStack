// Copyright (c) 2026 yuumei-02.
// See the license file for more information.

import "dart:io";

import "lexer.dart";
import "reporter.dart" as reporter;

enum Operator {
   Add,
   Sub,
   IMul,
   UMul,
   IDiv,
   UDiv;

   @override
   String toString() {
      switch (this) {
         case Add:  return "Add";
         case Sub:  return "Sub";
         case IMul: return "IMul";
         case UMul: return "UMul";
         case IDiv: return "IDiv";
         case UDiv: return "UDiv";
      }
   }
}

enum AstNodeKind {
   Module,
   Procedure,

   Print,

   Operator,
   PushInt;

   @override
   String toString() {
      switch (this) {
         case Module:    return "Module";
         case Procedure: return "Procedure";
         case Print:     return "Print";
         case Operator:  return "Operator";
         case PushInt:   return "PushInt";
      }
   }
}

sealed class AstNode {
   AstNodeKind kind;

   AstNode(this.kind);

   void display(Lexer? lexer, TreePrinter tree, bool last);
}

class AstNodeModule extends AstNode {
   String name;
   String path;
   List<AstNode> body;
   Lexer lexer;
   
   AstNodeModule._(this.name, this.path, this.body, this.lexer) : super(.Module);

   static AstNodeModule? parse(String path, Ast ast, ParsingState state) {
      Lexer? lexer = Lexer.parse_from_file_path(path);
      if (lexer == null) {
         state.enter_failure();
         return null;
      }

      String name = lexer.path.split('\\').last;
      List<AstNode> body = [];

   outer:
      while (true) {
         Token? token = lexer.next();

         switch (token?.kind) {
            case .Proc: {
               state.exit_panic();
               AstNodeProcedure? procedure = AstNodeProcedure.parse(lexer, ast, state);
               if (procedure == null) break;
               body.add(procedure);
            }
            
            case null: {
               state.exit_panic();
               break outer;
            }

            default: {
               if (state.panic) break;
               state.enter_panic();
               reporter.unexpected_token(lexer, token!, [.Proc]);
            }
         }
      }

      return AstNodeModule._(name, lexer.path, body, lexer);
   }

   void display(Lexer? _, TreePrinter tree, bool last) {
      stdout.writeln("${tree.display(last)}Module: $name");
      tree.increase_indent(last);
      stdout.writeln("${tree.display(false)}path: $path");

      if (body.isEmpty) {
         stdout.writeln("${tree.display(true)}body: empty");
      } else {
         stdout.writeln("${tree.display(true)}body");
         tree.increase_indent(true);

         for (int i = 0; i < body.length; ++i) {
            body[i].display(lexer, tree.clone(), i + 1 >= body.length);
         }
      }
   }
}

class AstNodeProcedure extends AstNode {
   Token name;
   List<AstNode> body;

   AstNodeProcedure._(this.name, this.body) : super(.Procedure);

   static AstNodeProcedure? parse(Lexer lexer, Ast ast, ParsingState state) {
      Token? name = lexer.next_and_expect(lexer, state, [.Identifier]);
      if (name == null) return null;

      Token? token = lexer.next_and_expect(lexer, state, [.Begin]);
      if (token == null) return null;

      List<AstNode> body = [];
      
   outer:
      while (true) {
         token = lexer.next();

         switch (token?.kind) {
            case .IntLiteral: {
               state.exit_panic();
               body.add(AstNodePushInt(token!));
            }

            case .Plus:
            case .Minus:
            case .IMul:
            case .UMul:
            case .IDiv:
            case .UDiv: {
               AstNodeOperator? op = AstNodeOperator.parse(token!);
               assert (op != null);
               body.add(op!);
            }

            case .Print: {
               body.add(AstNodePrint(token!));
            }

            case null:
            case .End: {
               state.exit_panic();
               break outer;
            }

            default: {
               if (state.panic) break;
               state.enter_panic();
               reporter.unexpected_token(lexer, token!, []);
            }
         }
      }
      
      return AstNodeProcedure._(name, body);
   }

   void display(Lexer? lexer, TreePrinter tree, bool last) {
      lexer!;
      
      stdout.writeln("${tree.display(last)}Procedure: ${name.string_literal}");
      tree.increase_indent(last);

      if (body.isEmpty) {
         stdout.writeln("${tree.display(true)}body: empty");
      } else {
         stdout.writeln("${tree.display(true)}body");
         tree.increase_indent(true);

         for (int i = 0; i < body.length; ++i) {
            body[i].display(lexer, tree.clone(), i + 1 >= body.length);
         }
      }
   }
}

class AstNodePushInt extends AstNode {
   Token token;

   AstNodePushInt(this.token) : super(.PushInt);

   void display(Lexer? _, TreePrinter tree, bool last) {
      stdout.writeln("${tree.display(last)}PushInt: ${token.int_literal}");
   }
}

class AstNodeOperator extends AstNode {
   Operator op;
   Token token;

   AstNodeOperator._(this.op, this.token) : super(.Operator);

   static AstNodeOperator? parse(Token token) {
      switch (token.kind) {
         case .Plus:  return AstNodeOperator._(.Add,  token);
         case .Minus: return AstNodeOperator._(.Sub,  token);
         case .IMul:  return AstNodeOperator._(.IMul, token);
         case .UMul:  return AstNodeOperator._(.UMul, token);
         case .IDiv:  return AstNodeOperator._(.IDiv, token);
         case .UDiv:  return AstNodeOperator._(.UDiv, token);
         default: return null;
      }
   }

   void display(Lexer? _, TreePrinter tree, bool last) {
      stdout.writeln("${tree.display(last)}Operator: $op");
   }
}

class AstNodePrint extends AstNode {
   Token location;
   
   AstNodePrint(this.location) : super(.Print) {
      assert (location.kind == .Print);
   }

   void display(Lexer? _, TreePrinter tree, bool last) {
      stdout.writeln("${tree.display(last)}IntrinsicPrint");
   }
}

class TreePrinter {
   String prefix = "";

   TreePrinter({ this.prefix = "" });

   TreePrinter clone() {
      return TreePrinter(prefix: prefix);
   }

   void increase_indent(bool last) {
      switch (last) {
         case false: prefix += "│ ";
         case true:  prefix += "  ";
      }
   }

   String display(bool last) {
      switch (last) {
         case false: return "$prefix├─";
         case true:  return "$prefix└─";
      }
   }
}

class ParsingState {
   bool failure = false;
   bool panic   = false;

   void enter_panic() {
      panic = true;
      failure = true;
   }

   void exit_panic() {
      panic = false;
   }

   void enter_failure() {
      failure = true;
   }
}

class Ast {
   List<AstNodeModule> modules;

   Ast._(this.modules);

   static Ast? parse_from_file_path(String path) {
      Ast self = Ast._([]);
      ParsingState state = ParsingState();
   
      AstNodeModule? root_module = AstNodeModule.parse(path, self, state);
      if (root_module == null) return null;
      if (state.failure)       return null;

      self.modules.insert(0, root_module);
      return self;
   }

   void dump() {
      stdout.writeln("Ast");
      for (int i = 0; i < modules.length; ++i) {
         modules[i].display(null, TreePrinter(), i + 1 >= modules.length);
      }
   }
}

