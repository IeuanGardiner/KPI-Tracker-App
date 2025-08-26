import React, { useMemo, useRef, useState } from "react";
import { motion } from "framer-motion";
import { addMinutes, differenceInMinutes, parseISO } from "date-fns";
import {
  Card,
  CardContent,
  CardHeader,
  CardTitle,
} from "@/components/ui/card";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from "@/components/ui/select";
import { Textarea } from "@/components/ui/textarea";
import { Badge } from "@/components/ui/badge";
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from "@/components/ui/table";
import { toast } from "sonner";
import {
  CalendarDays,
  Activity,
  AlertTriangle,
  Timer,
  Trash2,
  CheckCircle2,
  PlusCircle,
  Sparkles,
  LayoutGrid,
} from "lucide-react";

// ------- Types

type ProductionLine = "Line 1" | "Line 2" | "Line 3";

type KPIKey = "Accidents" | "Defects" | "Downtime";

interface BaseEntry {
  id: string;
  date: string; // ISO yyyy-MM-dd
  line: ProductionLine;
  kpi: KPIKey;
}

interface AccidentEntry extends BaseEntry {
  kpi: "Accidents";
  count: number;
  severity: "Minor" | "Major" | "Lost Time";
  shift: "Day" | "Evening" | "Night";
  reporter: string;
  description?: string;
}

interface DefectEntry extends BaseEntry {
  kpi: "Defects";
  count: number;
  defectType: "Quality" | "Rework" | "Scrap" | "Other";
  station?: string;
  description?: string;
}

interface DowntimeEntry extends BaseEntry {
  kpi: "Downtime";
  minutes: number;
  category: "Planned" | "Unplanned";
  cause: string;
  startTime?: string; // HH:MM
  endTime?: string; // HH:MM
}

type KPIEntry = AccidentEntry | DefectEntry | DowntimeEntry;

// ------- Helpers

const lines: ProductionLine[] = ["Line 1", "Line 2", "Line 3"];
const allKPIs: KPIKey[] = ["Accidents", "Defects", "Downtime"];
const todayIso = () => new Date().toISOString().slice(0, 10);

const uid = () => Math.random().toString(36).slice(2, 9);

const prettyTime = (hm?: string) => (hm ? hm : "–");

// Small chip button used in KPI selector
function Chip({
  active,
  onClick,
  children,
}: {
  active?: boolean;
  onClick?: () => void;
  children: React.ReactNode;
}) {
  return (
    <button
      aria-pressed={active}
      onClick={onClick}
      className={`rounded-full border px-3 py-1 text-sm transition hover:bg-slate-50 ${
        active ? "border-slate-900 bg-white shadow-sm" : "border-slate-200"
      }`}
    >
      {children}
    </button>
  );
}

// ------- Component

export default function App() {
  const [date, setDate] = useState<string>(todayIso());
  const [line, setLine] = useState<ProductionLine>("Line 1");

  // KPI selection (multi-select) — default show ALL forms at once
  const [selectedKPIs, setSelectedKPIs] = useState<Set<KPIKey>>(
    () => new Set(allKPIs)
  );

  // Refs so we can scroll/focus the chosen KPI card
  const refAcc = useRef<HTMLDivElement | null>(null);
  const refDef = useRef<HTMLDivElement | null>(null);
  const refDown = useRef<HTMLDivElement | null>(null);

  const focusCard = (k: KPIKey) => {
    const el = k === "Accidents" ? refAcc.current : k === "Defects" ? refDef.current : refDown.current;
    if (el) {
      el.scrollIntoView({ behavior: "smooth", block: "center" });
    }
  };

  const toggleKPI = (k: KPIKey) => {
    setSelectedKPIs((prev) => {
      const next = new Set(prev);
      if (next.has(k)) next.delete(k);
      else next.add(k);
      // ensure at least one visible so the page never goes empty
      if (next.size === 0) return new Set([k]);
      return next;
    });
    focusCard(k);
  };

  const showAll = () => setSelectedKPIs(new Set(allKPIs));
  const showNone = () => setSelectedKPIs(new Set());

  // Accidents form
  const [accCount, setAccCount] = useState(0);
  const [accSeverity, setAccSeverity] = useState<AccidentEntry["severity"]>("Minor");
  const [accShift, setAccShift] = useState<AccidentEntry["shift"]>("Day");
  const [accReporter, setAccReporter] = useState("");
  const [accDesc, setAccDesc] = useState("");

  // Defects form
  const [defCount, setDefCount] = useState(0);
  const [defType, setDefType] = useState<DefectEntry["defectType"]>("Quality");
  const [defStation, setDefStation] = useState("");
  const [defDesc, setDefDesc] = useState("");

  // Downtime form
  const [dtCategory, setDtCategory] = useState<DowntimeEntry["category"]>("Unplanned");
  const [dtCause, setDtCause] = useState("");
  const [dtStart, setDtStart] = useState("08:00");
  const [dtEnd, setDtEnd] = useState("08:30");

  const minutesComputed = useMemo(() => {
    try {
      const [sh, sm] = dtStart.split(":").map(Number);
      const [eh, em] = dtEnd.split(":").map(Number);
      const d = parseISO(`${date}T00:00:00`);
      const s = addMinutes(d, sh * 60 + sm);
      const e = addMinutes(d, eh * 60 + em);
      const diff = Math.max(0, differenceInMinutes(e, s));
      return diff;
    } catch {
      return 0;
    }
  }, [dtStart, dtEnd, date]);

  const [entries, setEntries] = useState<KPIEntry[]>([]);

  const uidSafeInt = (v: string) => (Number.isNaN(parseInt(v)) ? 0 : parseInt(v));

  const addAccident = () => {
    if (accCount <= 0) return toast.error("Accident count must be > 0");
    if (!accReporter.trim()) return toast.error("Please enter reporter name");
    const newEntry: AccidentEntry = {
      id: uid(),
      kpi: "Accidents",
      date,
      line,
      count: accCount,
      severity: accSeverity,
      shift: accShift,
      reporter: accReporter.trim(),
      description: accDesc.trim() || undefined,
    };
    setEntries((e) => [newEntry, ...e]);
    toast.success("Accident saved");
    setAccCount(0);
    setAccDesc("");
  };

  const addDefect = () => {
    if (defCount <= 0) return toast.error("Defect count must be > 0");
    const newEntry: DefectEntry = {
      id: uid(),
      kpi: "Defects",
      date,
      line,
      count: defCount,
      defectType: defType,
      station: defStation.trim() || undefined,
      description: defDesc.trim() || undefined,
    };
    setEntries((e) => [newEntry, ...e]);
    toast.success("Defect saved");
    setDefCount(0);
    setDefDesc("");
  };

  const addDowntime = () => {
    if (!dtCause.trim()) return toast.error("Please enter a cause");
    const newEntry: DowntimeEntry = {
      id: uid(),
      kpi: "Downtime",
      date,
      line,
      minutes: minutesComputed,
      category: dtCategory,
      cause: dtCause.trim(),
      startTime: dtStart,
      endTime: dtEnd,
    };
    setEntries((e) => [newEntry, ...e]);
    toast.success("Downtime saved");
    setDtCause("");
  };

  const removeEntry = (id: string) => setEntries((e) => e.filter((x) => x.id !== id));

  return (
    <div className="min-h-screen w-full bg-gradient-to-br from-slate-50 to-slate-100 p-6">
      <motion.div
        initial={{ opacity: 0, y: 8 }}
        animate={{ opacity: 1, y: 0 }}
        transition={{ duration: 0.4 }}
        className="mx-auto max-w-6xl space-y-6"
      >
        {/* Title Bar */}
        <div className="flex items-center justify-between">
          <div className="flex items-center gap-3">
            <Sparkles className="h-6 w-6" />
            <h1 className="text-2xl font-semibold tracking-tight">KPI Entry – Production Dashboard (Mock)</h1>
          </div>
          <Badge className="rounded-2xl px-3 py-1 text-xs">Single Screen</Badge>
        </div>

        {/* Global Filters */}
        <Card className="shadow-sm">
          <CardContent className="grid gap-4 p-4 md:grid-cols-3">
            <div className="space-y-2">
              <Label className="flex items-center gap-2">
                <CalendarDays className="h-4 w-4" />Date
              </Label>
              <Input type="date" value={date} onChange={(e) => setDate(e.target.value)} />
            </div>
            <div className="space-y-2">
              <Label>Production Line</Label>
              <Select value={line} onValueChange={(v: ProductionLine) => setLine(v)}>
                <SelectTrigger className="">
                  <SelectValue placeholder="Select line" />
                </SelectTrigger>
                <SelectContent>
                  {lines.map((l) => (
                    <SelectItem key={l} value={l}>
                      {l}
                    </SelectItem>
                  ))}
                </SelectContent>
              </Select>
            </div>

            {/* KPI Selector */}
            <div className="space-y-2">
              <Label className="flex items-center gap-2">
                <LayoutGrid className="h-4 w-4" />Select KPI(s)
              </Label>
              <div className="flex flex-wrap gap-2">
                {allKPIs.map((k) => (
                  <Chip key={k} active={selectedKPIs.has(k)} onClick={() => toggleKPI(k)}>
                    {k}
                  </Chip>
                ))}
                <div className="ml-auto flex gap-2">
                  <Button variant="outline" size="sm" onClick={showAll}>
                    Show all
                  </Button>
                  <Button variant="outline" size="sm" onClick={showNone}>
                    Hide all
                  </Button>
                </div>
              </div>
            </div>
          </CardContent>
        </Card>

        {/* KPI Cards — appear like pop-ups but inline; all can be shown at once */}
        <div className="grid gap-6 md:grid-cols-3">
          {/* Accidents */}
          {selectedKPIs.has("Accidents") && (
            <motion.div layout ref={refAcc} initial={{ scale: 0.98, opacity: 0 }} animate={{ scale: 1, opacity: 1 }}>
              <Card className="rounded-2xl shadow-sm ring-1 ring-black/5">
                <CardHeader className="pb-2">
                  <CardTitle className="flex items-center gap-2">
                    <Activity className="h-5 w-5" />Accidents
                  </CardTitle>
                </CardHeader>
                <CardContent className="space-y-3">
                  <div className="space-y-1">
                    <Label>Count</Label>
                    <Input
                      type="number"
                      min={0}
                      value={accCount}
                      onChange={(e) => setAccCount(uidSafeInt(e.target.value))}
                    />
                  </div>
                  <div className="space-y-1">
                    <Label>Severity</Label>
                    <Select
                      value={accSeverity}
                      onValueChange={(v: AccidentEntry["severity"]) => setAccSeverity(v)}
                    >
                      <SelectTrigger>
                        <SelectValue placeholder="Select severity" />
                      </SelectTrigger>
                      <SelectContent>
                        <SelectItem value="Minor">Minor</SelectItem>
                        <SelectItem value="Major">Major</SelectItem>
                        <SelectItem value="Lost Time">Lost Time</SelectItem>
                      </SelectContent>
                    </Select>
                  </div>
                  <div className="space-y-1">
                    <Label>Shift</Label>
                    <Select
                      value={accShift}
                      onValueChange={(v: AccidentEntry["shift"]) => setAccShift(v)}
                    >
                      <SelectTrigger>
                        <SelectValue placeholder="Select shift" />
                      </SelectTrigger>
                      <SelectContent>
                        <SelectItem value="Day">Day</SelectItem>
                        <SelectItem value="Evening">Evening</SelectItem>
                        <SelectItem value="Night">Night</SelectItem>
                      </SelectContent>
                    </Select>
                  </div>
                  <div className="space-y-1">
                    <Label>Reporter</Label>
                    <Input
                      value={accReporter}
                      onChange={(e) => setAccReporter(e.target.value)}
                      placeholder="Full name"
                    />
                  </div>
                  <div className="space-y-1">
                    <Label>Notes (optional)</Label>
                    <Textarea
                      value={accDesc}
                      onChange={(e) => setAccDesc(e.target.value)}
                      placeholder="Brief description"
                    />
                  </div>
                  <div className="pt-2">
                    <Button className="w-full" onClick={addAccident}>
                      <CheckCircle2 className="mr-2 h-4 w-4" />Save Accident
                    </Button>
                  </div>
                </CardContent>
              </Card>
            </motion.div>
          )}

          {/* Defects */}
          {selectedKPIs.has("Defects") && (
            <motion.div layout ref={refDef} initial={{ scale: 0.98, opacity: 0 }} animate={{ scale: 1, opacity: 1 }}>
              <Card className="rounded-2xl shadow-sm ring-1 ring-black/5">
                <CardHeader className="pb-2">
                  <CardTitle className="flex items-center gap-2">
                    <AlertTriangle className="h-5 w-5" />Defects
                  </CardTitle>
                </CardHeader>
                <CardContent className="space-y-3">
                  <div className="space-y-1">
                    <Label>Count</Label>
                    <Input
                      type="number"
                      min={0}
                      value={defCount}
                      onChange={(e) => setDefCount(uidSafeInt(e.target.value))}
                    />
                  </div>
                  <div className="space-y-1">
                    <Label>Type</Label>
                    <Select
                      value={defType}
                      onValueChange={(v: DefectEntry["defectType"]) => setDefType(v)}
                    >
                      <SelectTrigger>
                        <SelectValue placeholder="Select type" />
                      </SelectTrigger>
                      <SelectContent>
                        <SelectItem value="Quality">Quality</SelectItem>
                        <SelectItem value="Rework">Rework</SelectItem>
                        <SelectItem value="Scrap">Scrap</SelectItem>
                        <SelectItem value="Other">Other</SelectItem>
                      </SelectContent>
                    </Select>
                  </div>
                  <div className="space-y-1">
                    <Label>Station (optional)</Label>
                    <Input
                      value={defStation}
                      onChange={(e) => setDefStation(e.target.value)}
                      placeholder="e.g. Assembly 2"
                    />
                  </div>
                  <div className="space-y-1">
                    <Label>Notes (optional)</Label>
                    <Textarea
                      value={defDesc}
                      onChange={(e) => setDefDesc(e.target.value)}
                      placeholder="Brief description"
                    />
                  </div>
                  <div className="pt-2">
                    <Button className="w-full" onClick={addDefect}>
                      <CheckCircle2 className="mr-2 h-4 w-4" />Save Defect
                    </Button>
                  </div>
                </CardContent>
              </Card>
            </motion.div>
          )}

          {/* Downtime */}
          {selectedKPIs.has("Downtime") && (
            <motion.div layout ref={refDown} initial={{ scale: 0.98, opacity: 0 }} animate={{ scale: 1, opacity: 1 }}>
              <Card className="rounded-2xl shadow-sm ring-1 ring-black/5">
                <CardHeader className="pb-2">
                  <CardTitle className="flex items-center gap-2">
                    <Timer className="h-5 w-5" />Downtime (mins auto‑calculated)
                  </CardTitle>
                </CardHeader>
                <CardContent className="space-y-3">
                  <div className="grid grid-cols-2 gap-3">
                    <div className="space-y-1">
                      <Label>Start</Label>
                      <Input
                        type="time"
                        value={dtStart}
                        onChange={(e) => setDtStart(e.target.value)}
                      />
                    </div>
                    <div className="space-y-1">
                      <Label>End</Label>
                      <Input type="time" value={dtEnd} onChange={(e) => setDtEnd(e.target.value)} />
                    </div>
                  </div>
                  <div className="space-y-1">
                    <Label>Category</Label>
                    <Select
                      value={dtCategory}
                      onValueChange={(v: DowntimeEntry["category"]) => setDtCategory(v)}
                    >
                      <SelectTrigger>
                        <SelectValue placeholder="Select category" />
                      </SelectTrigger>
                      <SelectContent>
                        <SelectItem value="Unplanned">Unplanned</SelectItem>
                        <SelectItem value="Planned">Planned</SelectItem>
                      </SelectContent>
                    </Select>
                  </div>
                  <div className="space-y-1">
                    <Label>Cause</Label>
                    <Input
                      value={dtCause}
                      onChange={(e) => setDtCause(e.target.value)}
                      placeholder="e.g. Conveyor jam"
                    />
                  </div>
                  <div className="rounded-xl bg-slate-50 p-3 text-sm">
                    Calculated minutes: <span className="font-semibold">{minutesComputed}</span>
                  </div>
                  <div className="pt-2">
                    <Button className="w-full" onClick={addDowntime}>
                      <CheckCircle2 className="mr-2 h-4 w-4" />Save Downtime
                    </Button>
                  </div>
                </CardContent>
              </Card>
            </motion.div>
          )}
        </div>

        {/* Captured Entries */}
        <Card className="shadow-sm">
          <CardHeader className="pb-0">
            <CardTitle className="text-lg">Captured Entries</CardTitle>
          </CardHeader>
          <CardContent className="p-4">
            {entries.length === 0 ? (
              <div className="rounded-xl border border-dashed p-8 text-center text-slate-500">
                No entries yet. Use the KPI panels above to add rows.
              </div>
            ) : (
              <div className="overflow-x-auto">
                <Table>
                  <TableHeader>
                    <TableRow>
                      <TableHead>Date</TableHead>
                      <TableHead>Line</TableHead>
                      <TableHead>KPI</TableHead>
                      <TableHead>Details</TableHead>
                      <TableHead className="w-16"></TableHead>
                    </TableRow>
                  </TableHeader>
                  <TableBody>
                    {entries.map((e) => (
                      <TableRow key={e.id} className="hover:bg-slate-50">
                        <TableCell>{e.date}</TableCell>
                        <TableCell>{e.line}</TableCell>
                        <TableCell>
                          <Badge variant="secondary">{e.kpi}</Badge>
                        </TableCell>
                        <TableCell>
                          {e.kpi === "Accidents" && (
                            <div className="text-sm">
                              <div>
                                <span className="font-medium">Count:</span> {(e as AccidentEntry).count} • {" "}
                                <span className="font-medium">Severity:</span> {(e as AccidentEntry).severity} • {" "}
                                <span className="font-medium">Shift:</span> {(e as AccidentEntry).shift} • {" "}
                                <span className="font-medium">Reporter:</span> {(e as AccidentEntry).reporter}
                              </div>
                              {(e as AccidentEntry).description && (
                                <div className="text-slate-500">{(e as AccidentEntry).description}</div>
                              )}
                            </div>
                          )}
                          {e.kpi === "Defects" && (
                            <div className="text-sm">
                              <div>
                                <span className="font-medium">Count:</span> {(e as DefectEntry).count} • {" "}
                                <span className="font-medium">Type:</span> {(e as DefectEntry).defectType}{" "}
                                {(e as DefectEntry).station ? `• Station: ${(e as DefectEntry).station}` : ""}
                              </div>
                              {(e as DefectEntry).description && (
                                <div className="text-slate-500">{(e as DefectEntry).description}</div>
                              )}
                            </div>
                          )}
                          {e.kpi === "Downtime" && (
                            <div className="text-sm">
                              <div>
                                <span className="font-medium">Minutes:</span> {(e as DowntimeEntry).minutes} • {" "}
                                <span className="font-medium">Category:</span> {(e as DowntimeEntry).category} • {" "}
                                <span className="font-medium">Start:</span> {prettyTime((e as DowntimeEntry).startTime)} • {" "}
                                <span className="font-medium">End:</span> {prettyTime((e as DowntimeEntry).endTime)}
                              </div>
                              <div className="text-slate-500">Cause: {(e as DowntimeEntry).cause}</div>
                            </div>
                          )}
                        </TableCell>
                        <TableCell>
                          <Button variant="ghost" size="icon" onClick={() => removeEntry(e.id)}>
                            <Trash2 className="h-4 w-4" />
                          </Button>
                        </TableCell>
                      </TableRow>
                    ))}
                  </TableBody>
                </Table>
              </div>
            )}
          </CardContent>
        </Card>

        {/* Footer actions */}
        <div className="flex flex-col items-center justify-between gap-3 md:flex-row">
          <div className="text-sm text-slate-500">
            Select KPI(s) above to show their entry pop‑ups. You can keep all three
            visible and add rows rapidly with shared Date + Line context.
          </div>
          <div className="flex gap-2">
            <Button variant="outline" onClick={() => setEntries([])}>
              Clear Entries
            </Button>
            <Button
              onClick={() =>
                toast.message("Pretend submit", {
                  description: `${entries.length} rows would be submitted to Dataverse/SharePoint.`,
                })
              }
            >
              Submit All
            </Button>
          </div>
        </div>
      </motion.div>
    </div>
  );
}
