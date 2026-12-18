import { autocompletion, closeBrackets, closeBracketsKeymap, completionKeymap } from "@codemirror/autocomplete";
import { defaultKeymap, history, historyKeymap, indentWithTab } from "@codemirror/commands";
import { cpp } from "@codemirror/lang-cpp";
import { javascript } from "@codemirror/lang-javascript";
import { python } from "@codemirror/lang-python";
import { rust } from "@codemirror/lang-rust";
import { bracketMatching, foldGutter, foldKeymap, indentOnInput } from "@codemirror/language";
import { highlightSelectionMatches, searchKeymap } from "@codemirror/search";
import {
  Annotation,
  Compartment,
  EditorState,
  StateEffect,
  StateField,
  Transaction,
  type Extension,
} from "@codemirror/state";
import { oneDark } from "@codemirror/theme-one-dark";
import {
  Decoration,
  type DecorationSet,
  drawSelection,
  EditorView,
  highlightActiveLine,
  highlightActiveLineGutter,
  keymap,
  lineNumbers,
  WidgetType,
} from "@codemirror/view";
import { useEffect, useRef } from "react";
import type { RoomClient } from "../lib/client";
import type { DocClient } from "../lib/doc";
import { langOf, type Lang } from "../lib/languages";
import { fromChanges, toChanges, type TextChange } from "../lib/ot";

const Remote = Annotation.define<boolean>();

interface CaretInfo {
  pos: number;
  name: string;
  color: string;
}
const setCarets = StateEffect.define<CaretInfo[]>();

class CaretWidget extends WidgetType {
  constructor(
    readonly name: string,
    readonly color: string,
  ) {
    super();
  }
  eq(o: CaretWidget) {
    return o.name === this.name && o.color === this.color;
  }
  toDOM() {
    const s = document.createElement("span");
    s.className = "cm-remote-caret";
    s.style.borderLeftColor = this.color;
    const l = document.createElement("span");
    l.className = "cm-remote-label";
    l.textContent = this.name;
    l.style.background = this.color;
    s.appendChild(l);
    return s;
  }
  ignoreEvent() {
    return true;
  }
}

const caretField = StateField.define<DecorationSet>({
  create: () => Decoration.none,
  update(v, tr) {
    v = v.map(tr.changes);
    for (const e of tr.effects)
      if (e.is(setCarets))
        v = Decoration.set(
          e.value.map((c) =>
            Decoration.widget({ widget: new CaretWidget(c.name, c.color), side: 1 }).range(
              Math.max(0, Math.min(c.pos, tr.state.doc.length)),
            ),
          ),
          true,
        );
    return v;
  },
  provide: (f) => EditorView.decorations.from(f),
});

function langExt(l: Lang): Extension {
  switch (l) {
    case "c":
    case "cpp":
    case "cuda":
      return cpp();
    case "rust":
      return rust();
    case "python":
      return python();
    case "javascript":
      return javascript({ jsx: true });
    case "typescript":
      return javascript({ typescript: true, jsx: true });
    default:
      return [];
  }
}

export function CodeEditor({
  doc,
  client,
  editable,
  fontSize,
  onRun,
}: {
  doc: DocClient;
  client: RoomClient;
  editable: boolean;
  fontSize: number;
  onRun: () => void;
}) {
  const host = useRef<HTMLDivElement>(null);
  const viewRef = useRef<EditorView | null>(null);
  const roComp = useRef(new Compartment());
  const runRef = useRef(onRun);
  runRef.current = onRun;
  const editableRef = useRef(editable);
  editableRef.current = editable;
  const lang = langOf(doc.name);

  useEffect(() => {
    const theme = EditorView.theme({
      "&": { height: "100%", fontSize: fontSize + "px", backgroundColor: "#0b1020" },
      ".cm-scroller": { fontFamily: "'JetBrains Mono','Fira Code',ui-monospace,SFMono-Regular,Menlo,Consolas,monospace", lineHeight: "1.55" },
      ".cm-gutters": { backgroundColor: "#0b1020", borderRight: "1px solid #1e293b", color: "#475569" },
      ".cm-activeLine": { backgroundColor: "rgba(124,58,237,0.07)" },
      ".cm-activeLineGutter": { backgroundColor: "rgba(124,58,237,0.12)" },
      "&.cm-focused": { outline: "none" },
      ".cm-remote-caret": {
        position: "relative",
        borderLeft: "2px solid",
        marginLeft: "-1px",
        marginRight: "-1px",
        pointerEvents: "none",
      },
      ".cm-remote-label": {
        position: "absolute",
        top: "-1.35em",
        left: "-2px",
        fontSize: "10px",
        lineHeight: "14px",
        padding: "0 4px",
        borderRadius: "3px 3px 3px 0",
        color: "#0b1020",
        whiteSpace: "nowrap",
        fontFamily: "system-ui,sans-serif",
        fontWeight: "700",
        zIndex: "10",
      },
    });

    const state = EditorState.create({
      doc: doc.text,
      extensions: [
        lineNumbers(),
        highlightActiveLineGutter(),
        foldGutter(),
        history(),
        drawSelection(),
        indentOnInput(),
        bracketMatching(),
        closeBrackets(),
        autocompletion(),
        highlightActiveLine(),
        highlightSelectionMatches(),
        EditorState.tabSize.of(4),
        EditorState.lineSeparator.of("\n"),
        keymap.of([
          { key: "Mod-Enter", run: () => (runRef.current(), true) },
          ...closeBracketsKeymap,
          ...defaultKeymap,
          ...searchKeymap,
          ...historyKeymap,
          ...foldKeymap,
          ...completionKeymap,
          indentWithTab,
        ]),
        oneDark,
        theme,
        langExt(lang),
        caretField,
        roComp.current.of(EditorState.readOnly.of(!editableRef.current)),
        EditorView.updateListener.of((u) => {
          const remote = u.transactions.some((t) => t.annotation(Remote));
          if (u.docChanged && !remote) {
            const changes: TextChange[] = [];
            u.changes.iterChanges((fa, ta, _fb, _tb, ins) => changes.push({ from: fa, to: ta, insert: ins.toString() }));
            try {
              doc.local(fromChanges(u.startState.doc.length, changes));
            } catch (e) {
              console.error("OT desync, restoring editor from document model", e);
              const v = u.view;
              queueMicrotask(() =>
                v.dispatch({
                  changes: { from: 0, to: v.state.doc.length, insert: doc.text },
                  annotations: [Remote.of(true), Transaction.addToHistory.of(false)],
                }),
              );
            }
          }
          if (!remote && (u.selectionSet || u.docChanged)) {
            const s = u.state.selection.main;
            client.sendCursor(doc.id, s.anchor, s.head);
          }
        }),
      ],
    });
    const view = new EditorView({ state, parent: host.current! });
    viewRef.current = view;

    const unDoc = doc.subscribe((e) => {
      const ann = [Remote.of(true), Transaction.addToHistory.of(false)];
      if (e.t === "remote")
        view.dispatch({ changes: toChanges(e.op).map((c) => ({ from: c.from, to: c.to, insert: c.insert })), annotations: ann });
      else view.dispatch({ changes: { from: 0, to: view.state.doc.length, insert: doc.text }, annotations: ann });
    });

    const refreshCarets = () => {
      const users = client.state.room?.users ?? [];
      const list: CaretInfo[] = [];
      client.cursors.forEach((c) => {
        const u = users.find((x) => x.id === c.user);
        if (u && !u.you && c.file === doc.id) list.push({ pos: c.head, name: u.name, color: u.color });
      });
      view.dispatch({ effects: setCarets.of(list), annotations: Remote.of(true) });
    };
    const unCur = client.onCursors(refreshCarets);
    refreshCarets();

    return () => {
      unDoc();
      unCur();
      view.destroy();
      viewRef.current = null;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [doc, client, fontSize, lang]);

  useEffect(() => {
    viewRef.current?.dispatch({ effects: roComp.current.reconfigure(EditorState.readOnly.of(!editable)) });
  }, [editable]);

  return <div ref={host} className="h-full w-full overflow-hidden" />;
}
