## Modals (MessageBox, FileDialog, Dialog) open, hold the pointer and close the
## same way (dialogs/modal.nim): while open they are on their own hit-test layer,
## so the page under them -- however deeply nested -- gets none of its clicks;
## closed, the page has the pointer back.

import std/[strutils, unittest]
import rui
import ui_harness
from raylib import KeyboardKey

proc buttonNamed(root: Widget, text: string): Widget =
  ## The Button captioned `text` somewhere under `root`.
  if root of Button and Button(root).text == text: return root
  for c in root.children:
    let hit = c.buttonNamed(text)
    if hit != nil: return hit

type Modal = object
  name: string
  make: proc(): Widget
  show: proc(w: Widget)
  isOpen: proc(w: Widget): bool
  answer: proc(w: Widget): Point   ## where a click closes it

let modals = @[
  Modal(name: "MessageBox",
        make: proc(): Widget = newMessageBox(message = "Sure?", buttons = mbOKCancel),
        show: proc(w: Widget) = MessageBox(w).show(),
        isOpen: proc(w: Widget): bool = MessageBox(w).isVisible,
        answer: proc(w: Widget): Point =
          let m = MessageBox(w)
          let b = dialogButtons(panelRect(m.bounds, m.dialogWidth, m.dialogHeight),
                                m.buttons)[0].rect
          Point(x: b.x + b.width / 2, y: b.y + b.height / 2)),
  Modal(name: "FileDialog",
        make: proc(): Widget = newFileDialog(dialogWidth = 360.0, dialogHeight = 240.0),
        show: proc(w: Widget) = FileDialog(w).show(),
        isOpen: proc(w: Widget): bool = FileDialog(w).isVisible,
        answer: proc(w: Widget): Point = centre(w.buttonNamed("Cancel"))),
  Modal(name: "Dialog",
        make: proc(): Widget =
          let d = newDialog(title = "x", closeOnBackdrop = true)
          d.addChild(newLabel(text = "hello"))
          d,
        show: proc(w: Widget) = Dialog(w).show(),
        isOpen: proc(w: Widget): bool = Dialog(w).isOpen,
        answer: proc(w: Widget): Point = Point(x: 4, y: 4)),   # the backdrop
]

proc page(clicks: ptr int): (Widget, Widget) =
  ## A button nested a few containers deep, covering the middle of the screen
  ## where a dialog's buttons land: deeper than the modal, so preferred by depth.
  let button = newButton(text = "page", onClick = proc() = inc clicks[])
  let inner = newVStack(padding = 0.0)
  inner.addChild(button.frame(width = 380, height = 260))
  let outer = newVStack(padding = 10.0)
  outer.addChild(inner)
  (Widget(outer), Widget(button))

suite "every modal holds the pointer and lets it go the same way":
  for m in modals:
    let md = m
    test md.name & ": the page under it gets no clicks; answering closes it":
      var clicks = 0
      let (body, button) = page(addr clicks)
      let modal = md.make()
      let root = stack(body, modal)
      let r = newRig(root, 400, 300)
      r.click(button)
      check clicks == 1
      md.show(modal)
      r.frame()
      check md.isOpen(modal)
      r.click(button)                       # the button is under the backdrop
      check clicks == 1 and md.isOpen(modal)
      let p = md.answer(modal)
      r.click(p.x, p.y)
      check not md.isOpen(modal)
      r.frame()
      r.click(button)                       # closed: the page is back
      check clicks == 2

    test md.name & ": Escape closes it":
      var clicks = 0
      let (body, button) = page(addr clicks)
      let modal = md.make()
      let r = newRig(stack(body, modal), 400, 300)
      md.show(modal)
      r.frame()
      r.key(KeyboardKey.Escape)
      check not md.isOpen(modal)
      r.frame()
      r.click(button)
      check clicks == 1

suite "a message box holds its message":
  proc shown(message: string, w = 800, h = 600): (Rig, MessageBox) =
    let root = newVStack()
    let box = newMessageBox(message = message, buttons = mbYesNo)
    root.addChild(box)
    let r = newRig(root, w, h)
    box.show()
    r.frame()
    (r, box)

  test "a short message leaves the panel at its given size":
    let (_, box) = shown("Sure?")
    check box.messagePanel == panelRect(box.bounds, box.dialogWidth, box.dialogHeight)

  test "a long one wraps, and the panel grows to hold it":
    for message in ["word ".repeat(120), "no_place_to_break_".repeat(40), "line\n".repeat(20)]:
      let (r, box) = shown(message)
      let panel = box.messagePanel
      let text = box.messageRect
      check panel.width == box.dialogWidth and panel.height > box.dialogHeight
      check text.x >= panel.x and text.x + text.width <= panel.x + panel.width
      let yes = dialogButtons(panel, box.buttons)[0]
      check text.y >= panel.y and text.y + text.height <= yes.rect.y
      r.click(yes.rect.x + 5, yes.rect.y + 5)          # drawn and clicked in one place
      check box.dialogResult == mrYes

  test "it never outgrows the window":
    let (_, box) = shown("word ".repeat(3000))
    let panel = box.messagePanel
    check panel.y >= 0 and panel.y + panel.height <= 600
