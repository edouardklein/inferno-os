import * as Surface from "kryon/host/surface";
import * as State from "edit_state";
import { Session } from "kryon/session";
import { TextAlign } from "kryon/text_align";
import { TreeRootBounds } from "kryon/tree";
import { Box } from "kryon/tsx/box";
import { Text } from "kryon/tsx/text";
import { Button } from "kryon/tsx/button";
import { TextField } from "kryon/tsx/text_field";
import * as NativeArea from "kryon/text_area";
import { TextArea } from "kryon/tsx/text_area";

function Action(session: Session, key: s32, x: float32, y: float32,
    width: float32, height: float32, label: string): void {
    if (Button({session: session, props: {key: u64(key),
        bounds: {x: x, y: y, width: width, height: height}, label: label}})) { State.Command(key); }
}

function Menus(session: Session): void {
    const top = float32(State.BarH);
    if (State.menu_open === s32(State.MenuFile)) {
        <Box session={session} props={{key: u64(100),
            bounds: {x: 2.0, y: top, width: 108.0, height: 114.0}, fill: State.menu_bg}}/>;
        Action(session, s32(101), 4.0, top + 2.0, 104.0, 20.0, "New");
        Action(session, s32(102), 4.0, top + 24.0, 104.0, 20.0, "Open...");
        Action(session, s32(103), 4.0, top + 46.0, 104.0, 20.0, "Save");
        Action(session, s32(104), 4.0, top + 68.0, 104.0, 20.0, "Save As...");
        Action(session, s32(105), 4.0, top + 90.0, 104.0, 20.0, "Exit");
    } else if (State.menu_open === s32(State.MenuEdit) || State.menu_open === s32(State.MenuPopup)) {
        const x: float32 = State.menu_open === s32(State.MenuEdit) ? 56.0 : State.popup_x;
        const y: float32 = State.menu_open === s32(State.MenuEdit) ? top : State.popup_y;
        <Box session={session} props={{key: u64(110),
            bounds: {x: x, y: y, width: 88.0, height: 70.0}, fill: State.menu_bg}}/>;
        Action(session, s32(111), x + 2.0, y + 2.0, 84.0, 20.0, "Cut");
        Action(session, s32(112), x + 2.0, y + 24.0, 84.0, 20.0, "Copy");
        Action(session, s32(113), x + 2.0, y + 46.0, 84.0, 20.0, "Paste");
    } else if (State.menu_open === s32(State.MenuSearch)) {
        <Box session={session} props={{key: u64(120),
            bounds: {x: 110.0, y: top, width: 168.0, height: 114.0}, fill: State.menu_bg}}/>;
        Action(session, s32(121), 112.0, top + 2.0, 164.0, 20.0, "Find ...");
        Action(session, s32(122), 112.0, top + 24.0, 164.0, 20.0, "Replace with...");
        Action(session, s32(123), 112.0, top + 46.0, 164.0, 20.0, "Find Again");
        Action(session, s32(124), 112.0, top + 68.0, 164.0, 20.0, "Find and Replace");
        Action(session, s32(125), 112.0, top + 90.0, 164.0, 20.0, "Find and Replace All");
    } else if (State.menu_open === s32(State.MenuOptions)) {
        <Box session={session} props={{key: u64(130),
            bounds: {x: 176.0, y: top, width: 112.0, height: 48.0}, fill: State.menu_bg}}/>;
        Action(session, s32(131), 178.0, top + 2.0, 108.0, 20.0, State.is_limbo ? "[x] Limbo" : "[ ] Limbo");
        Action(session, s32(132), 178.0, top + 24.0, 108.0, 20.0, "Indent");
    }
}

function Prompt(session: Session, width: float32, input: State.FrameInput): void {
    if (State.dialog_mode === s32(State.DialogNone)) { return; }
    const top = float32(State.BarH);
    <Box session={session} props={{key: u64(20),
        bounds: {x: 0.0, y: top, width: width, height: float32(State.PromptH)}, fill: State.prompt_bg}}/>;
    <Box session={session} props={{key: u64(21),
        bounds: {x: 0.0, y: float32(s32(State.BarH) + s32(State.PromptH)) - 1.0, width: width, height: 1.0},
        fill: State.dark}}/>;
    if (State.dialog_mode === s32(State.DialogConfirmNew) || State.dialog_mode === s32(State.DialogConfirmOpen)
        || State.dialog_mode === s32(State.DialogConfirmExit)) {
        <Text session={session} props={{key: u64(22),
            bounds: {x: 6.0, y: top + 4.0, width: 260.0, height: 20.0},
            text: "File was changed. Discard changes?", size: s32(12), vertical_align: TextAlign.TextAlignCenter}}/>;
        Action(session, s32(23), 274.0, top + 4.0, 56.0, 20.0, "Yes");
        Action(session, s32(24), 336.0, top + 4.0, 56.0, 20.0, "No");
    } else {
        <Text session={session} props={{key: u64(22),
            bounds: {x: 6.0, y: top + 4.0, width: 96.0, height: 20.0},
            text: State.DialogLabel(), size: s32(12), vertical_align: TextAlign.TextAlignCenter}}/>;
        const result = TextField({session: session, state: nativeRef(State.dialog_field),
            props: {key: u64(25), focus_id: s32(25),
                bounds: {x: 104.0, y: top + 3.0, width: width - 230.0, height: 22.0},
                max_bytes: s32(510), input: input.field}});
        if (result.committed) { State.SubmitDialog(); }
        else if (result.escaped) { State.dialog_mode = s32(State.DialogNone); }
        Action(session, s32(26), width - 120.0, top + 4.0, 52.0, 20.0, "OK");
        Action(session, s32(27), width - 64.0, top + 4.0, 60.0, 20.0, "Cancel");
    }
}

function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    const bounds = TreeRootBounds(session);
    const width: float32 = bounds.width < 240.0 ? float32(State.WinW) : bounds.width;
    const height: float32 = bounds.height < 160.0 ? float32(State.WinH) : bounds.height;
    const input = State.Prepare(session, width, height, nativeSlice(State.typed_bytes));
    <Box session={session} props={{key: u64(1),
        bounds: {x: 0.0, y: 0.0, width: width, height: height}, fill: State.grey}}/>;
    <Box session={session} props={{key: u64(2),
        bounds: {x: 0.0, y: float32(State.BarH) - 1.0, width: width, height: 1.0}, fill: State.dark}}/>;
    Action(session, s32(10), 2.0, 2.0, 52.0, 20.0, "File");
    Action(session, s32(11), 56.0, 2.0, 52.0, 20.0, "Edit");
    Action(session, s32(12), 110.0, 2.0, 64.0, 20.0, "Search");
    Action(session, s32(13), 176.0, 2.0, 68.0, 20.0, "Options");
    <Text session={session} props={{key: u64(19),
        bounds: {x: 252.0, y: 2.0, width: width - 256.0, height: 20.0},
        text: State.Header(), size: s32(12), vertical_align: TextAlign.TextAlignCenter}}/>;
    Prompt(session, width, input);
    const areaInput = State.PrepareArea(input.area);
    const spans: NativeSlice<NativeArea.ColorSpan> = nativeSlice(State.ta_spans);
    const result = TextArea({session: session, props: {
        key: u64(30), focus_id: s32(30),
        bounds: {x: 2.0, y: input.body_top + 2.0, width: width - 4.0, height: height - input.body_top - 4.0},
        value: TextView(nativeSlice(State.doc)), cursor: State.ta_cursor, anchor: State.ta_anchor,
        scroll_y: State.ta_scroll_y, focused: State.ta_focused && State.dialog_mode === s32(State.DialogNone),
        selecting: State.ta_selecting, preferred_x: State.ta_pref_x, preferred_x_valid: State.ta_pref_x_valid,
        max_bytes: s32(State.MaxDocBytes), colors: spans, wrap: false, input: areaInput}});
    State.CommitArea(result);
    Menus(session);
}

export function main(): s32 { return State.Run(Draw); }
