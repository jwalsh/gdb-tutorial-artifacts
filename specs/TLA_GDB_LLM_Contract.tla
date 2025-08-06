-------------------------------- MODULE TLA_GDB_LLM_Contract --------------------------------
EXTENDS Naturals, Sequences, FiniteSets, TLC

\* Constants for the model
CONSTANTS 
    Commands,    \* Set of possible GDB commands
    Responses,   \* Set of possible GDB responses
    LLMQueries,  \* Set of possible LLM queries
    LLMResponses \* Set of possible LLM responses

VARIABLES
    gdbState,       \* Current state of GDB (running, stopped, etc.)
    programState,   \* State of the program being debugged
    llmContext,     \* Information available to the LLM
    gdbCommand,     \* Current command sent to GDB
    gdbResponse,    \* Current response from GDB
    llmQuery,       \* Current query sent to LLM
    llmResponse,    \* Current response from LLM
    userInput,      \* Input from the user
    userOutput      \* Output to the user

vars == << gdbState, programState, llmContext, gdbCommand, gdbResponse, 
           llmQuery, llmResponse, userInput, userOutput >>

\* Type invariant
TypeInvariant ==
    /\ gdbState \in {"idle", "running", "stopped", "error"}
    /\ gdbCommand \in Commands \union {<<>>}
    /\ gdbResponse \in Responses \union {<<>>}
    /\ llmQuery \in LLMQueries \union {<<>>}
    /\ llmResponse \in LLMResponses \union {<<>>}
    /\ userInput \in [type: {"command", "query"}, content: STRING]
    /\ userOutput \in Sequences(STRING)

\* Initial state
Init ==
    /\ gdbState = "idle"
    /\ programState = {}
    /\ llmContext = {}
    /\ gdbCommand = <<>>
    /\ gdbResponse = <<>>
    /\ llmQuery = <<>>
    /\ llmResponse = <<>>
    /\ userInput = [type |-> "command", content |-> ""]
    /\ userOutput = <<>>

\* User sends a GDB command
UserSendsGDBCommand ==
    /\ userInput.type = "command"
    /\ gdbState \in {"idle", "stopped"}
    /\ gdbCommand' = userInput.content
    /\ userInput' = [type |-> "command", content |-> ""]
    /\ UNCHANGED << gdbState, programState, llmContext, gdbResponse, 
                   llmQuery, llmResponse, userOutput >>

\* GDB processes a command
GDBProcessesCommand ==
    /\ gdbCommand # <<>>
    /\ gdbResponse' = IF gdbCommand \in Commands
                     THEN "Valid response to " \o gdbCommand
                     ELSE "Error: Unknown command"
    /\ gdbState' = IF gdbCommand \in Commands 
                  THEN "running"
                  ELSE "error"
    /\ programState' = IF gdbCommand \in Commands
                      THEN programState \union {gdbCommand}
                      ELSE programState
    /\ llmContext' = llmContext \union {[command |-> gdbCommand, response |-> gdbResponse']}
    /\ gdbCommand' = <<>>
    /\ UNCHANGED << llmQuery, llmResponse, userInput, userOutput >>

\* GDB finishes execution
GDBFinishesExecution ==
    /\ gdbState = "running"
    /\ gdbState' = "stopped"
    /\ userOutput' = Append(userOutput, gdbResponse)
    /\ UNCHANGED << programState, llmContext, gdbCommand, gdbResponse, 
                   llmQuery, llmResponse, userInput >>

\* User sends a query to LLM
UserSendsLLMQuery ==
    /\ userInput.type = "query"
    /\ llmQuery' = userInput.content
    /\ userInput' = [type |-> "query", content |-> ""]
    /\ UNCHANGED << gdbState, programState, llmContext, gdbCommand, 
                   gdbResponse, llmResponse, userOutput >>

\* LLM processes a query
LLMProcessesQuery ==
    /\ llmQuery # <<>>
    /\ llmResponse' = "LLM response based on: " \o llmQuery
    /\ llmQuery' = <<>>
    /\ userOutput' = Append(userOutput, llmResponse')
    /\ UNCHANGED << gdbState, programState, llmContext, gdbCommand, 
                   gdbResponse, userInput >>

\* LLM sends a command to GDB (on behalf of the user)
LLMSendsGDBCommand ==
    /\ gdbState \in {"idle", "stopped"}
    /\ \E cmd \in Commands: 
        /\ gdbCommand' = cmd
        /\ userOutput' = Append(userOutput, "LLM generated command: " \o cmd)
    /\ UNCHANGED << gdbState, programState, llmContext, gdbResponse, 
                   llmQuery, llmResponse, userInput >>

\* Next-state relation
Next ==
    \/ UserSendsGDBCommand
    \/ GDBProcessesCommand
    \/ GDBFinishesExecution
    \/ UserSendsLLMQuery
    \/ LLMProcessesQuery
    \/ LLMSendsGDBCommand

\* Safety property: GDB is always in a valid state
GDBInValidState ==
    gdbState \in {"idle", "running", "stopped", "error"}

\* Safety property: LLM cannot directly modify program state
LLMNotModifyingProgramState ==
    [][\/ /\ llmResponse' # llmResponse
         /\ programState' = programState
      \/ UNCHANGED llmResponse]_vars

\* Liveness property: GDB eventually responds to commands
GDBEventuallyResponds ==
    [](gdbCommand # <<>> ~> gdbResponse # <<>>)

\* Liveness property: LLM eventually responds to queries
LLMEventuallyResponds ==
    [](llmQuery # <<>> ~> llmResponse # <<>>)

\* Specification
Spec == Init /\ [][Next]_vars
        /\ WF_vars(GDBProcessesCommand) 
        /\ WF_vars(GDBFinishesExecution)
        /\ WF_vars(LLMProcessesQuery)

====================================================================