## MessageBox Widget - RUI2
##
## A modal dialog for messages and confirmations: Info, Warning, Error, Question.
##
## The widget covers the whole screen, because that is the only way to dim what
## is behind it -- renderPass clips every widget to its own bounds, so a dialog
## sized to its panel could not paint an overlay around itself. `bounds` is the
## screen; `panelRect` is the box in the middle.

import rui_core
import rui_drawing
import modal
import std/options

import raylib

import messagebox_layout
export messagebox_layout

proc finish(widget: Widget, res: MessageBoxResult)
proc messagePanel*(widget: Widget): Rect
proc messageRect*(widget: Widget): Rect

const
  MessageLeft = 70.0'f32       # past the symbol
  MessageRight = 20.0'f32
  MessageTop = 58.0'f32        # below the title bar
  MessageBottom = ButtonHeight + 30.0'f32
  ScreenMargin = 20.0'f32

func messageStyle(color = Color()): TextStyle =
  TextStyle(fontFamily: "", fontSize: 14.0, color: color)

defineWidget(MessageBox):
  props:
    title: string = "Message"
    message: string = ""
    messageType: MessageBoxType = mbInfo
    buttons: MessageBoxButtons = mbOK
    dialogWidth: float32 = 400.0
    dialogHeight: float32 = 200.0

  state:
    isVisible: bool
    dialogResult: MessageBoxResult
    hoverResult: MessageBoxResult

  actions:
    onClose(res: MessageBoxResult)

  init:
    initModal(widget)

  events:
    on_mouse_down:
      if not widget.isVisible:
        return false
      let panel = messagePanel(widget)
      for button in dialogButtons(panel, widget.buttons):
        if button.rect.contains(event.mousePos.x, event.mousePos.y):
          widget.finish(button.res)
          return true
      # A modal swallows every click, including the ones that miss a button.
      return true

    on_mouse_move:
      if not widget.isVisible:
        return false
      let panel = messagePanel(widget)
      var newHover = mrNone
      for button in dialogButtons(panel, widget.buttons):
        if button.rect.contains(event.mousePos.x, event.mousePos.y):
          newHover = button.res
          break
      if newHover != widget.hoverResult:
        widget.hoverResult = newHover
        widget.isDirty = true
      return true

    on_key_down:
      if not widget.isVisible:
        return false
      # Escape cancels; Enter takes the first (affirmative) button.
      let res = case event.key
                of Escape:
                  if widget.buttons == mbOK: mrOK else: mrCancel
                of Enter, KpEnter:
                  buttonLabels(widget.buttons)[0][1]
                else:
                  mrNone
      if res == mrNone:
        return false
      widget.finish(res)
      return true

  layout:
    # Fill the screen so the dim overlay has somewhere to go.
    widget.bounds = overlayBounds(widget)

  render:
    if not widget.isVisible:
      return

    let intent = intentFor(widget.messageType)
    let panel = messagePanel(widget)
    let props = drawModalFrame(widget, panel, widget.title, intent)

    let iconRect = Rect(x: panel.x + 20, y: panel.y + 50, width: 32, height: 32)
    drawAlertSymbol(iconRect, alertLevelFor(widget.messageType),
                    props.foregroundColor)

    drawTextLayout(TextLayout(
      text: widget.message, rect: messageRect(widget), wrap: true, align: TextAlign.Left,
      style: messageStyle(props.foregroundColor.get(Color(r: 60, g: 60, b: 60, a: 255)))))

    for button in dialogButtons(panel, widget.buttons):
      let bProps = currentTheme.getThemeProps(intent,
        if button.res == widget.hoverResult: Hovered else: Normal)
      drawButton(button.rect, button.label, bProps,
                 hovered = button.res == widget.hoverResult)

proc messageHeight(box: MessageBox): float32 =
  ## The height of the message, wrapped to the panel's width.
  measureTextWrapped(box.message, messageStyle(),
                     box.dialogWidth - MessageLeft - MessageRight).height

proc messagePanel*(widget: Widget): Rect =
  ## The box in the middle of the screen: `dialogWidth` by `dialogHeight`, or
  ## taller for a message that needs it, as far as the window allows. Painting
  ## and clicks both read this, so they cannot drift apart.
  let box = MessageBox(widget)
  let needed = MessageTop + box.messageHeight + MessageBottom
  let tallest = max(box.dialogHeight, box.bounds.height - ScreenMargin)
  panelRect(box.bounds, box.dialogWidth, clamp(needed, box.dialogHeight, tallest))

proc messageRect*(widget: Widget): Rect =
  ## Where the message goes: midway between the title bar and the buttons.
  let box = MessageBox(widget)
  let panel = box.messagePanel
  let room = panel.height - MessageTop - MessageBottom
  let height = min(box.messageHeight, room)
  Rect(x: panel.x + MessageLeft, y: panel.y + MessageTop + (room - height) / 2,
       width: panel.width - MessageLeft - MessageRight, height: height)

proc finish(widget: Widget, res: MessageBoxResult) =
  ## Close with `res`, the button or key that answered.
  let box = MessageBox(widget)
  box.isVisible = false
  box.dialogResult = res
  closeModal(box)
  if box.onClose != nil:
    box.onClose(res)

proc show*(widget: MessageBox) =
  ## Display the dialog.
  widget.isVisible = true
  widget.dialogResult = mrNone
  widget.hoverResult = mrNone
  openModal(widget)
