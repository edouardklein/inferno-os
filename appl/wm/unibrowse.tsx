import * as Surface from "kryon/host/surface";
import * as State from "unibrowse_state";
import * as Model from "unibrowse_model";
import { Session } from "kryon/session";
import { TextAlign } from "kryon/text_align";
import { TreeRootBounds } from "kryon/tree";
import { Box } from "kryon/tsx/box";
import { Text } from "kryon/tsx/text";
import { Button } from "kryon/tsx/button";
import { TextField } from "kryon/tsx/text_field";

function List(session: Session, x: float32, y: float32, width: float32, rows: s32): void {
    State.ListScroll(rows, s32(0));
    const listWidth = width - 46.0;
    const height = float32(rows * s32(State.RowH));
    <Box session={session} props={{key: u64(200),
        bounds: {x: x, y: y, width: listWidth, height: height}, fill: State.light}}/>;
    if (Button({session: session, props: {key: u64(201),
        bounds: {x: x + listWidth + 4.0, y: y, width: 42.0, height: 22.0}, label: "Up"}})) {
        State.ListScroll(rows, -rows);
    }
    if (Button({session: session, props: {key: u64(202),
        bounds: {x: x + listWidth + 4.0, y: y + height - 22.0, width: 42.0, height: 22.0}, label: "Down"}})) {
        State.ListScroll(rows, rows);
    }
    for (let row = s32(0); row < rows; row += s32(1)) {
        const index = State.list_scroll + row;
        if (s64(index) >= State.list_entries.count) { break; }
        if (Button({session: session, props: {key: u64(s32(210) + row),
            bounds: {x: x + 1.0, y: y + float32(row * s32(State.RowH)),
                width: listWidth - 2.0, height: float32(State.RowH)},
            label: State.ListLabel(index)}})) {
            State.ListOpen(index);
            return;
        }
    }
}

function Navigation(session: Session): void {
    <Box session={session} props={{key: u64(2),
        bounds: {x: 4.0, y: 4.0, width: float32(State.LeftW), height: 198.0}, fill: State.panel_bg}}/>;
    if (Button({session: session, props: {key: u64(10),
        bounds: {x: 8.0, y: 8.0, width: 148.0, height: 24.0}, label: "By Category"}})) {
        State.Mode(State.ViewCategory);
    }
    if (Button({session: session, props: {key: u64(11),
        bounds: {x: 8.0, y: 36.0, width: 148.0, height: 24.0}, label: "By number"}})) {
        State.Mode(State.ViewNumber);
    }
    if (Button({session: session, props: {key: u64(12),
        bounds: {x: 8.0, y: 64.0, width: 148.0, height: 24.0}, label: "Symbol wordsearch"}})) {
        State.Mode(State.ViewSearch);
    }
    if (Button({session: session, props: {key: u64(13),
        bounds: {x: 8.0, y: 92.0, width: 148.0, height: 24.0}, label: "Font information"}})) {
        State.Mode(State.ViewFont);
    }
    if (Button({session: session, props: {key: u64(14),
        bounds: {x: 8.0, y: 168.0, width: 72.0, height: 24.0}, label: "Inspector"}})) {
        State.show_inspector = !State.show_inspector;
    }
    if (Button({session: session, props: {key: u64(15),
        bounds: {x: 84.0, y: 168.0, width: 72.0, height: 24.0}, label: "Font"}})) {
        State.OpenFontChooser();
    }
}

function Table(session: Session, x: float32): void {
    for (let row = s32(0); row < Model.Tablerows; row += s32(1)) {
        const rowCode = State.table_base + row * s32(Model.Tablecols);
        const y = 14.0 + float32(row * s32(44));
        <Text session={session} props={{key: u64(s32(300) + row),
            bounds: {x: x + 6.0, y: y, width: 46.0, height: 38.0},
            text: State.Hex(rowCode), size: s32(12), vertical_align: TextAlign.TextAlignCenter}}/>;
        for (let column = s32(0); column < Model.Tablecols; column += s32(1)) {
            const code = rowCode + column;
            const cx = x + 56.0 + float32(column * s32(46));
            if (code === State.currc) {
                <Box session={session} props={{key: u64(s32(310) + row * s32(8) + column),
                    bounds: {x: cx - 1.0, y: y - 1.0, width: 44.0, height: 40.0}, fill: State.sel_bg}}/>;
            }
            if (Button({session: session, props: {key: u64(s32(340) + row * s32(8) + column),
                bounds: {x: cx, y: y, width: 42.0, height: 38.0}, label: State.Glyph(code)}})) {
                State.ChooseChar(code);
            }
        }
    }
    if (Button({session: session, props: {key: u64(390),
        bounds: {x: x + 56.0, y: 160.0, width: 68.0, height: 26.0}, label: "Next"}})) { State.Page(s32(1)); }
    if (Button({session: session, props: {key: u64(391),
        bounds: {x: x + 130.0, y: 160.0, width: 68.0, height: 26.0}, label: "Prev"}})) { State.Page(s32(-1)); }
}

function Inspector(session: Session, width: float32, height: float32): void {
    if (!State.show_inspector) { return; }
    const y = float32(State.InspectorY);
    const ih = height - y - 4.0;
    <Box session={session} props={{key: u64(400),
        bounds: {x: 4.0, y: y, width: width - 8.0, height: ih}, fill: State.panel_bg}}/>;
    <Box session={session} props={{key: u64(401),
        bounds: {x: 4.0, y: y, width: width - 8.0, height: 1.0}, fill: State.dark}}/>;
    <Text session={session} props={{key: u64(402),
        bounds: {x: 10.0, y: y + 8.0, width: 48.0, height: 24.0},
        text: "Glyph:", size: s32(12), vertical_align: TextAlign.TextAlignCenter}}/>;
    <Box session={session} props={{key: u64(403),
        bounds: {x: 60.0, y: y + 6.0, width: 32.0, height: 28.0}, fill: State.light}}/>;
    <Text session={session} props={{key: u64(404),
        bounds: {x: 60.0, y: y + 6.0, width: 32.0, height: 28.0},
        text: State.Glyph(State.currc), size: s32(16),
        align: TextAlign.TextAlignCenter, vertical_align: TextAlign.TextAlignCenter}}/>;
    <Text session={session} props={{key: u64(405),
        bounds: {x: width - 90.0, y: y + 8.0, width: 76.0, height: 24.0},
        text: State.Hex(State.currc), size: s32(13),
        align: TextAlign.TextAlignEnd, vertical_align: TextAlign.TextAlignCenter}}/>;
    if (State.cur_info.found) {
        <Text session={session} props={{key: u64(406),
            bounds: {x: 10.0, y: y + 40.0, width: width - 20.0, height: 18.0},
            text: State.Info(s32(0)), size: s32(12)}}/>;
        <Text session={session} props={{key: u64(407),
            bounds: {x: 10.0, y: y + 60.0, width: width - 20.0, height: 18.0},
            text: State.Info(s32(1)), size: s32(12)}}/>;
        if (State.cur_info.old_len > s64(0)) {
            <Text session={session} props={{key: u64(408),
                bounds: {x: 10.0, y: y + 78.0, width: width - 160.0, height: 18.0},
                text: State.Info(s32(2)), size: s32(12)}}/>;
        }
    } else {
        <Text session={session} props={{key: u64(406),
            bounds: {x: 10.0, y: y + 40.0, width: width - 20.0, height: 18.0},
            text: "No entry found in unicode table", size: s32(12)}}/>;
    }
    if (Button({session: session, props: {key: u64(410),
        bounds: {x: width - 144.0, y: y + ih - 28.0, width: 64.0, height: 22.0}, label: "Snarf"}})) {
        State.SnarfPutChar(State.currc);
    }
    if (Button({session: session, props: {key: u64(411),
        bounds: {x: width - 74.0, y: y + ih - 28.0, width: 64.0, height: 22.0}, label: "Paste"}})) {
        State.SnarfPasteChar();
    }
}

function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    const bounds = TreeRootBounds(session);
    const width: float32 = bounds.width < 420.0 ? float32(State.WinW) : bounds.width;
    const height: float32 = bounds.height < 260.0 ? float32(State.WinH) : bounds.height;
    const input = State.Prepare(session, nativeSlice(State.typed_bytes));
    <Box session={session} props={{key: u64(1),
        bounds: {x: 0.0, y: 0.0, width: width, height: height}, fill: State.grey}}/>;
    Navigation(session);
    const x = float32(State.LeftW) + 10.0;
    const rw = width - x - 6.0;
    <Box session={session} props={{key: u64(3),
        bounds: {x: x, y: 4.0, width: rw, height: 198.0}, fill: State.panel_bg}}/>;
    if (State.active_view === s32(State.ViewCategory)) {
        <Text session={session} props={{key: u64(30),
            bounds: {x: x + 6.0, y: 8.0, width: rw - 12.0, height: 18.0},
            text: "Unicode Blocks (By Category)", size: s32(12)}}/>;
        List(session, x + 6.0, 30.0, rw - 12.0, s32(State.ListRows));
    } else if (State.active_view === s32(State.ViewNumber)) {
        <Text session={session} props={{key: u64(30),
            bounds: {x: x + 8.0, y: 16.0, width: 140.0, height: 22.0},
            text: "Hex unicode value", size: s32(12), vertical_align: TextAlign.TextAlignCenter}}/>;
        const result = TextField({session: session, state: nativeRef(State.num_field),
            props: {key: u64(31), focus_id: s32(31),
                bounds: {x: x + 152.0, y: 16.0, width: 100.0, height: 22.0},
                max_bytes: s32(16), input: input}});
        if (result.committed) { State.NumberGo(); }
        if (Button({session: session, props: {key: u64(32),
            bounds: {x: x + 260.0, y: 16.0, width: 60.0, height: 22.0}, label: "Go"}})) { State.NumberGo(); }
    } else if (State.active_view === s32(State.ViewSearch)) {
        <Text session={session} props={{key: u64(30),
            bounds: {x: x + 6.0, y: 8.0, width: 60.0, height: 22.0},
            text: "Search:", size: s32(12), vertical_align: TextAlign.TextAlignCenter}}/>;
        const result = TextField({session: session, state: nativeRef(State.srch_field),
            props: {key: u64(33), focus_id: s32(33),
                bounds: {x: x + 66.0, y: 8.0, width: rw - 144.0, height: 22.0},
                max_bytes: s32(120), input: input}});
        if (result.committed) { State.SearchGo(); }
        if (Button({session: session, props: {key: u64(34),
            bounds: {x: x + rw - 72.0, y: 8.0, width: 66.0, height: 22.0}, label: "Find"}})) { State.SearchGo(); }
        if (State.notice_msg.count > s64(0)) {
            <Text session={session} props={{key: u64(35),
                bounds: {x: x + 6.0, y: 36.0, width: rw - 12.0, height: 20.0},
                text: State.Notice(), size: s32(12)}}/>;
        } else { List(session, x + 6.0, 34.0, rw - 12.0, s32(7)); }
    } else if (State.active_view === s32(State.ViewFont)) {
        <Text session={session} props={{key: u64(30),
            bounds: {x: x + 6.0, y: 8.0, width: rw - 12.0, height: 18.0},
            text: State.FontName(), size: s32(12)}}/>;
        List(session, x + 6.0, 30.0, rw - 12.0, s32(State.ListRows));
    } else if (State.active_view === s32(State.ViewTable)) { Table(session, x); }
    Inspector(session, width, height);
}

export function main(): s32 { return State.Run(Draw); }
