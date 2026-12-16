Attribute VB_Name = "SpaceMouse"
' SW spacemouse emulator - by Steven Bunting
'
' create new macro
' assign keyboard shortcut to it
'   1 finger = turn the model. The pointer position where you pressed the key is the centre; the further you move from it, the faster it turns
'   2 fingers slide = pan
'   2 fingers, pinch = zoom
'   add Shift/Ctrl/Alt = 1 finger pans / zooms / rolls instead
'   stop the finger = the turn stops (see SPRING_MS)
'   release the key to stop
'
' Esc = cancel
'

Option Explicit

Const HOLD_KEY As Long = &H41 ' set to anything SW keyboard shortcut menu will accept

Const DEAD_PX As Double = 10
Const FULL_PX As Double = 250
Const EXPO As Double = 1.6
Const TURN_SPEED As Double = 2.5
Const ROLL_SPEED As Double = 2
Const PAN_SPEED As Double = 0.2
Const ZOOM_SPEED As Double = 1.5
Const SLIDE_PAN As Double = 0.012
Const PINCH_ZOOM As Double = 0.15
Const PUSH_ZOOMS_IN As Boolean = True
Const SPRING_MS As Double = 60 ' pointer still this long = centre returns to pointer (time constant also). 0 = off
Const STILL_PX As Double = 2   ' pointer motion less than this = still

Const VK_LBUTTON As Long = 1, VK_RBUTTON As Long = 2, VK_ESCAPE As Long = &H1B
Const VK_SHIFT As Long = &H10, VK_CONTROL As Long = &H11, VK_MENU As Long = &H12

Private Type POINTAPI
    x As Long
    y As Long
End Type

Private Type MSG
    hwnd As LongPtr
    message As Long
    wParam As LongPtr
    lParam As LongPtr
    time As Long
    pt As POINTAPI
End Type

Private Declare PtrSafe Function GetAsyncKeyState Lib "user32" (ByVal vKey As Long) As Integer
Private Declare PtrSafe Function GetCursorPos Lib "user32" (p As POINTAPI) As Long
Private Declare PtrSafe Function GetForegroundWindow Lib "user32" () As LongPtr
Private Declare PtrSafe Function GetWindowThreadProcessId Lib "user32" (ByVal hwnd As LongPtr, pid As Long) As Long
Private Declare PtrSafe Function GetCurrentProcessId Lib "kernel32" () As Long
Private Declare PtrSafe Function PeekMessageW Lib "user32" (m As MSG, ByVal hwnd As LongPtr, ByVal first As Long, ByVal last As Long, ByVal remove As Long) As Long
Private Declare PtrSafe Function timeGetTime Lib "winmm" () As Long
Private Declare PtrSafe Sub Sleep Lib "kernel32" (ByVal ms As Long)

Dim slideX As Double, slideY As Double, pinch As Double

Sub main()
    Dim swApp As Object, doc As Object, view As Object
    Dim cx As Double, cy As Double, p As POINTAPI, still As POINTAPI
    Dim heldStart As Boolean, isDrawing As Boolean
    Dim mode As String, lastMode As String
    Dim now As Long, last As Long, lastSlide As Long, lastMove As Long
    Dim dt As Double, dx As Double, dy As Double, d As Double, v As Double, k As Double

    On Error GoTo finish
    Set swApp = Application.SldWorks
    Set doc = swApp.ActiveDoc
    If doc Is Nothing Then Exit Sub
    isDrawing = (doc.GetType = 3)
    heldStart = IsDown(HOLD_KEY)
    If Not heldStart Then WaitForMouseUp
    GetCursorPos still
    cx = still.x: cy = still.y
    last = timeGetTime
    lastMove = last
    lastSlide = last - 1000

    Do While KeepGoing(heldStart)
        now = timeGetTime
        dt = (now - last) / 1000
        If dt > 0.05 Then dt = 0.05
        last = now
        TakeMessages
        Set view = doc.ActiveView
        If view Is Nothing Then Exit Do

        mode = "turn"
        If IsDown(VK_SHIFT) Then mode = "pan"
        If IsDown(VK_CONTROL) Then mode = "zoom"
        If IsDown(VK_MENU) Then mode = "roll"
        If isDrawing And mode <> "zoom" Then mode = "pan"

        GetCursorPos p
        If pinch <> 0 Or slideX <> 0 Or slideY <> 0 Then lastSlide = now
        If mode <> lastMode Or now - lastSlide < 150 Then cx = p.x: cy = p.y
        lastMode = mode

        ' spring: when the pointer stops, pull the centre to the pointer so the motion stops
        If Abs(p.x - still.x) + Abs(p.y - still.y) >= STILL_PX Then
            still = p
            lastMove = now
        ElseIf SPRING_MS > 0 And now - lastMove > SPRING_MS Then
            k = 1 - Exp(-dt * 1000 / SPRING_MS)
            cx = cx + (p.x - cx) * k
            cy = cy + (p.y - cy) * k
        End If

        If pinch <> 0 Then view.ZoomByFactor Exp(pinch * PINCH_ZOOM)
        If slideX <> 0 Or slideY <> 0 Then view.TranslateBy slideX * SLIDE_PAN, slideY * SLIDE_PAN

        dx = p.x - cx
        dy = p.y - cy
        d = (dx * dx + dy * dy) ^ 0.5
        If d > DEAD_PX Then
            v = (d - DEAD_PX) / (FULL_PX - DEAD_PX)
            If v > 1 Then v = 1
            v = v ^ EXPO * dt / d
            Select Case mode
                Case "turn": view.RotateAboutCenter dy * v * TURN_SPEED, dx * v * TURN_SPEED
                Case "pan": view.TranslateBy dx * v * PAN_SPEED, -dy * v * PAN_SPEED
                Case "zoom": view.ZoomByFactor Exp(IIf(PUSH_ZOOMS_IN, -dy, dy) * v * ZOOM_SPEED)
                Case "roll": view.RollBy -dx * v * ROLL_SPEED
            End Select
            Sleep 1
        Else
            Sleep 8
        End If
    Loop

finish:
    last = timeGetTime
    Do While InFront() And timeGetTime - last < 3000
        TakeMessages
        If Not (IsDown(HOLD_KEY) Or IsDown(VK_LBUTTON) Or IsDown(VK_RBUTTON)) Then Exit Do
        Sleep 10
    Loop
    TakeMessages
End Sub

Private Function IsDown(ByVal key As Long) As Boolean
    IsDown = (GetAsyncKeyState(key) And &H8000) <> 0
End Function

Private Function InFront() As Boolean
    Dim pid As Long
    GetWindowThreadProcessId GetForegroundWindow(), pid
    InFront = (pid = GetCurrentProcessId())
End Function

Private Function KeepGoing(ByVal heldStart As Boolean) As Boolean
    If Not InFront() Or IsDown(VK_ESCAPE) Then Exit Function
    If heldStart Then
        KeepGoing = IsDown(HOLD_KEY)
    Else
        KeepGoing = Not (IsDown(VK_LBUTTON) Or IsDown(VK_RBUTTON))
    End If
End Function

Private Sub WaitForMouseUp()
    Dim i As Long
    For i = 1 To 100
        If Not IsDown(VK_LBUTTON) Then Exit Sub
        Sleep 10
    Next
End Sub

Private Sub TakeMessages()
    Dim m As MSG, steps As Double
    slideX = 0: slideY = 0: pinch = 0
    Do While PeekMessageW(m, 0, &H100, &H109, 1) <> 0
    Loop
    Do While PeekMessageW(m, 0, &H200, &H20E, 1) <> 0
        If m.message = &H20A Or m.message = &H20E Then
            steps = WheelSteps(m.wParam)
            If m.message = &H20E Then
                slideX = slideX - steps
            ElseIf (m.wParam And 8) <> 0 Then
                pinch = pinch + steps
            Else
                slideY = slideY - steps
            End If
        End If
    Loop
End Sub

Private Function WheelSteps(ByVal wParam As LongPtr) As Double
    Dim high As Long
    high = CLng((wParam And &HFFFF0000) \ &H10000) And &HFFFF&
    If high >= &H8000& Then high = high - &H10000
    WheelSteps = high / 120
End Function

