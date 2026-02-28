if exists("b:current_syntax")
  finish
endif

" Timestamps: HH:MM:SS.mmm (nnn)
syn match sflogTimestamp /\d\{2}:\d\{2}:\d\{2}\.\d\+\s*(\d\+)/

" Log levels / event types
syn keyword sflogUserDebug     USER_DEBUG
syn keyword sflogSystem        SYSTEM_METHOD_ENTRY SYSTEM_METHOD_EXIT SYSTEM_CONSTRUCTOR_ENTRY SYSTEM_CONSTRUCTOR_EXIT SYSTEM_MODE_ENTER SYSTEM_MODE_EXIT
syn keyword sflogCodeUnit      CODE_UNIT_STARTED CODE_UNIT_FINISHED
syn keyword sflogSoql          SOQL_EXECUTE_BEGIN SOQL_EXECUTE_END
syn keyword sflogDml           DML_BEGIN DML_END
syn keyword sflogFlow          FLOW_START_INTERVIEWS FLOW_START_INTERVIEW FLOW_ELEMENT_BEGIN FLOW_ELEMENT_END FLOW_VALUE_ASSIGNMENT FLOW_INTERVIEW_FINISHED FLOW_START_INTERVIEW_BEGIN FLOW_START_INTERVIEW_END FLOW_ACTIONCALL_DETAIL FLOW_ASSIGNMENT_DETAIL FLOW_LOOP_DETAIL FLOW_RULE_DETAIL FLOW_SUBFLOW_DETAIL FLOW_BULK_ELEMENT_BEGIN FLOW_BULK_ELEMENT_END FLOW_BULK_ELEMENT_DETAIL
syn keyword sflogValidation    VALIDATION_RULE VALIDATION_FORMULA VALIDATION_PASS VALIDATION_FAIL VALIDATION_ERROR
syn keyword sflogWorkflow      WF_RULE_EVAL_BEGIN WF_RULE_EVAL_END WF_RULE_EVAL_VALUE WF_CRITERIA_BEGIN WF_CRITERIA_END WF_FORMULA WF_ACTION WF_ACTIONS_END WF_RULE_NOT_EVALUATED
syn keyword sflogTrigger       EXECUTION_STARTED EXECUTION_FINISHED
syn keyword sflogCallout       CALLOUT_REQUEST CALLOUT_RESPONSE
syn keyword sflogHeap          HEAP_ALLOCATE HEAP_DEALLOCATE STATEMENT_EXECUTE VARIABLE_SCOPE_BEGIN VARIABLE_SCOPE_END VARIABLE_ASSIGNMENT
syn keyword sflogLimit         LIMIT_USAGE LIMIT_USAGE_FOR_NS CUMULATIVE_LIMIT_USAGE CUMULATIVE_LIMIT_USAGE_END

" Fatal / Error
syn keyword sflogFatal         FATAL_ERROR
syn match   sflogException     /EXCEPTION_THROWN/
syn match   sflogError         /\cERROR.*/

" Debug levels
syn match sflogDebugLevel      /\[DEBUG\]/
syn match sflogInfoLevel       /\[INFO\]/
syn match sflogWarnLevel       /\[WARN\]/
syn match sflogErrorLevel      /\[ERROR\]/
syn match sflogFineLevel       /\[FINE\]/
syn match sflogFinerLevel      /\[FINER\]/
syn match sflogFinestLevel     /\[FINEST\]/

" SOQL queries (text after SOQL_EXECUTE_BEGIN)
syn region sflogSoqlQuery      start=/\[.*\]/ end=/$/ contained containedin=sflogSoql

" Numbers in log lines (row counts, ms, etc.)
syn match sflogNumber          /\<\d\+\>/

" Pipe delimiters
syn match sflogPipe            /|/

" Log header line
syn match sflogHeader          /^\d\+\.\d\+\s\+APEX_CODE,.*/
syn match sflogHeader          /^\d\+\.\d\+\s\+APEX_PROFILING,.*/

" USER_DEBUG output lines (the actual debug message content)
syn match sflogDebugMsg        /USER_DEBUG\s*\[.*\]\s*|.*/ contains=sflogUserDebug,sflogDebugLevel,sflogNumber,sflogPipe

" Highlight links
hi def link sflogTimestamp     Number
hi def link sflogUserDebug     Function
hi def link sflogSystem        Comment
hi def link sflogCodeUnit      Keyword
hi def link sflogSoql          Type
hi def link sflogSoqlQuery     String
hi def link sflogDml           PreProc
hi def link sflogFlow          Special
hi def link sflogValidation    Constant
hi def link sflogWorkflow      Identifier
hi def link sflogTrigger       Statement
hi def link sflogCallout       Underlined
hi def link sflogHeap          Comment
hi def link sflogLimit         WarningMsg
hi def link sflogFatal         ErrorMsg
hi def link sflogException     ErrorMsg
hi def link sflogError         ErrorMsg
hi def link sflogDebugLevel    Function
hi def link sflogInfoLevel     Type
hi def link sflogWarnLevel     WarningMsg
hi def link sflogErrorLevel    ErrorMsg
hi def link sflogFineLevel     Comment
hi def link sflogFinerLevel    Comment
hi def link sflogFinestLevel   Comment
hi def link sflogNumber        Number
hi def link sflogPipe          Delimiter
hi def link sflogHeader        Title
hi def link sflogDebugMsg      Normal

let b:current_syntax = "sflog"
