(** GDB-LLM Integration Contract in Coq **)
Require Import Coq.Lists.List.
Require Import Coq.Strings.String.
Import ListNotations.

(** Basic Types **)
Inductive GDBState : Type :=
  | Idle : GDBState
  | Running : GDBState
  | Stopped : GDBState
  | Error : GDBState.

Inductive CommandType : Type :=
  | Break : string -> CommandType      (* Set breakpoint *)
  | Continue : CommandType             (* Continue execution *)
  | Step : CommandType                 (* Step instruction *)
  | Print : string -> CommandType      (* Print expression *)
  | Backtrace : CommandType            (* Show call stack *)
  | Info : string -> CommandType       (* Get information *)
  | Unknown : string -> CommandType.   (* Unknown command *)

Inductive ResponseType : Type :=
  | Success : string -> ResponseType    (* Command succeeded *)
  | Failure : string -> ResponseType    (* Command failed *)
  | StateChange : GDBState -> ResponseType (* GDB state changed *)
  | DataOutput : string -> ResponseType  (* Data output *)
  | NoResponse : ResponseType.          (* No response yet *)

(** Command-Response Records **)
Record CommandResponse := {
  command : CommandType;
  response : ResponseType;
  state_before : GDBState;
  state_after : GDBState;
  timestamp : nat
}.

(** LLM Context Management **)
Definition Context := list CommandResponse.

(** Add a command-response pair to the context **)
Definition add_to_context (ctx : Context) (cr : CommandResponse) : Context :=
  cr :: ctx.

(** Query Types from User to LLM **)
Inductive QueryType : Type :=
  | ExplainError : string -> QueryType          (* Explain an error message *)
  | SuggestCommand : string -> QueryType        (* Suggest next command *)
  | ExplainState : QueryType                    (* Explain program state *)
  | AnalyzeBacktrace : QueryType                (* Analyze call stack *)
  | ExplainCode : string -> QueryType           (* Explain code at location *)
  | GeneralQuestion : string -> QueryType.      (* General debugging question *)

(** Contract Properties **)

(** LLM must have context before answering queries **)
Definition has_sufficient_context (ctx : Context) (q : QueryType) : Prop :=
  match q with
  | ExplainError err => exists cr, In cr ctx /\ 
                         match cr.(response) with
                         | Failure s => String.contains s err
                         | _ => False
                         end
  | SuggestCommand _ => length ctx > 0
  | ExplainState => exists cr, In cr ctx /\ 
                    match cr.(command) with
                    | Print _ => True
                    | Info _ => True
                    | _ => False
                    end
  | AnalyzeBacktrace => exists cr, In cr ctx /\ cr.(command) = Backtrace
  | ExplainCode loc => True  (* Requires code access beyond context *)
  | GeneralQuestion _ => True
  end.

(** LLM cannot modify program state directly **)
Definition cannot_modify_state (ctx : Context) (ctx' : Context) : Prop :=
  forall cr, In cr ctx' -> In cr ctx \/ 
    (~ In cr ctx -> cr.(command) = Unknown "").

(** LLM must provide reasoning with suggestions **)
Definition suggestion_has_reasoning (suggestion : string) : Prop :=
  String.contains suggestion "because" \/ String.contains suggestion "since" \/ 
  String.contains suggestion "reason".

(** LLM must be consistent with GDB's behavior **)
Definition consistent_with_gdb (ctx : Context) (suggestion : CommandType) : Prop :=
  match suggestion with
  | Break loc => True  (* Always allowed *)
  | Continue => exists cr, In cr ctx /\ cr.(state_after) = Stopped
  | Step => exists cr, In cr ctx /\ cr.(state_after) = Stopped
  | Print expr => True  (* Always allowed *)
  | Backtrace => True  (* Always allowed *)
  | Info category => True  (* Always allowed *)
  | Unknown _ => False  (* Never suggest unknown commands *)
  end.

(** Example System State **)
Definition example_context : Context := [
  {| command := Break "main.c:42"; 
     response := Success "Breakpoint 1 set at main.c:42"; 
     state_before := Idle; 
     state_after := Idle; 
     timestamp := 1 |};
  {| command := Continue; 
     response := StateChange Stopped; 
     state_before := Idle; 
     state_after := Stopped; 
     timestamp := 2 |};
  {| command := Print "x"; 
     response := DataOutput "x = 42"; 
     state_before := Stopped; 
     state_after := Stopped; 
     timestamp := 3 |}
].

(** Proof of concept: checking if a context satisfies a property **)
Example sufficient_context_for_state_query : 
  has_sufficient_context example_context ExplainState.
Proof.
  unfold has_sufficient_context.
  exists {| command := Print "x"; 
           response := DataOutput "x = 42"; 
           state_before := Stopped; 
           state_after := Stopped; 
           timestamp := 3 |}.
  split.
  - simpl. right. right. left. reflexivity.
  - simpl. reflexivity.
Qed.

(** Future Theorem: LLM suggestions based on sufficient context are always safe **)
(* 
Theorem llm_suggestions_safe : 
  forall ctx query suggestion,
    has_sufficient_context ctx query ->
    consistent_with_gdb ctx suggestion ->
    safe_to_execute suggestion.
*)