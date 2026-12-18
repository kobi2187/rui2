## End-to-end client for the scripted form tutorial.
##
##   nim c examples/tutorial/form_script_client.nim
##   examples/tutorial/form_script_client

import client
import std/[json, options, os]

proc fail(message: string) =
  stderr.writeLine("FAIL: " & message)
  quit(1)

proc fieldValue(client: ScriptClient, widgetId, field: string): Option[JsonNode] =
  let response = client.query(widgetId, @[field])
  if response.isNone:
    return none(JsonNode)

  let data = response.get()
  if data.kind != JObject or not data.hasKey(widgetId) or
      not data[widgetId].hasKey(field):
    return none(JsonNode)
  some(data[widgetId][field])

proc widgetBool(client: ScriptClient, widgetId, field: string): Option[bool] =
  let value = client.fieldValue(widgetId, field)
  if value.isNone or value.get().kind != JBool:
    return none(bool)
  some(value.get().getBool())

proc widgetText(client: ScriptClient, widgetId, field: string): Option[string] =
  let value = client.fieldValue(widgetId, field)
  if value.isNone or value.get().kind != JString:
    return none(string)
  some(value.get().getStr())

proc expectDisabled(client: ScriptClient, expected: bool, stage: string) =
  let disabled = client.widgetBool("submit", "disabled")
  if disabled.isNone or disabled.get() != expected:
    fail(stage & ": expected submit.disabled = " & $expected)

proc main() =
  let scriptDir = getAppDir() / "form_script"
  let client = newScriptClient(scriptDir, "form_script_client")
  client.setTimeout(10.0)

  if not client.waitForWidget("submit", timeout = 10.0):
    fail("form app did not respond at " & scriptDir)

  client.expectDisabled(true, "initial state")
  echo "PASS: submit initially disabled"

  if not client.setText("nameInput", "Ada Lovelace"):
    fail("could not set nameInput")
  if not client.setText("emailInput", "invalid-email"):
    fail("could not set invalid email")
  client.expectDisabled(true, "invalid email")
  echo "PASS: invalid email keeps submit disabled"

  if not client.setText("nameInput", "Ada Lovelace"):
    fail("could not set nameInput")
  if not client.setText("emailInput", "ada@example.com"):
    fail("could not set valid email")
  client.expectDisabled(false, "valid form")
  echo "PASS: name and valid email enable submit"

  if not client.click("submit"):
    fail("could not click submit")
  let message = client.widgetText("message", "text")
  if message.isNone or message.get() != "Welcome, Ada Lovelace!":
    fail("unexpected message text: " &
         (if message.isSome: message.get() else: "<unavailable>"))
  echo "PASS: submit displays Welcome, Ada Lovelace!"

when isMainModule:
  main()