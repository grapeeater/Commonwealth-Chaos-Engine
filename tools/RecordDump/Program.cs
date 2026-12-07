// ccedump - research helper: query Fallout4.esm + DLC with Mutagen.
// usage:
//   ccedump find <regex> [type]      list records whose EditorID matches (optional record type filter, e.g. NPC_, PACK)
//   ccedump dump <edid|formid> [...] print full record(s)
using System.Text.RegularExpressions;
using Mutagen.Bethesda;
using Mutagen.Bethesda.Fallout4;
using Mutagen.Bethesda.Plugins.Records;

var dataDir = Environment.GetEnvironmentVariable("FO4_DATA") ?? @"C:\Program Files (x86)\Steam\steamapps\common\Fallout 4\Data";
var files = (Environment.GetEnvironmentVariable("FO4_MODS") ?? "Fallout4.esm").Split(';');
if (args.Length < 2) { Console.WriteLine("usage: find <regex> [type] | dump <edid|formid>..."); return; }

var mods = files.Select(f => Fallout4Mod.CreateFromBinaryOverlay(Path.Combine(dataDir, f), Fallout4Release.Fallout4)).ToList();

if (args[0] == "shape") { foreach (var n in args.Skip(1)) Shape.Print(n); return; }
if (args[0] == "find")
{
    var rx = new Regex(args[1], RegexOptions.IgnoreCase);
    string? type = args.Length > 2 ? args[2].ToUpperInvariant() : null;
    foreach (var mod in mods)
        foreach (var rec in mod.EnumerateMajorRecords())
        {
            if (rec.EditorID is null || !rx.IsMatch(rec.EditorID)) continue;
            var sig = RecSig(rec);
            if (type != null && sig.ToUpperInvariant() != type) continue;
            Console.WriteLine($"{sig} {rec.FormKey.ID:X6} {rec.EditorID}");
        }
}
else if (args[0] == "dump")
{
    foreach (var key in args.Skip(1))
    {
        foreach (var mod in mods)
            foreach (var rec in mod.EnumerateMajorRecords())
            {
                bool hit = string.Equals(rec.EditorID, key, StringComparison.OrdinalIgnoreCase)
                           || rec.FormKey.ID.ToString("X6").Equals(key.TrimStart('0').PadLeft(6, '0'), StringComparison.OrdinalIgnoreCase);
                if (!hit) continue;
                Console.WriteLine($"==== {RecSig(rec)} {rec.FormKey.ID:X6} {rec.EditorID}");
                try { var sb = new Noggog.StructuredStrings.StructuredStringBuilder(); ((Noggog.StructuredStrings.IPrintable)rec).Print(sb, null); Console.WriteLine(sb.ToString()); }
                catch (Exception e) { Console.WriteLine(rec.ToString() + " (print failed: " + e.Message + ")"); }
            }
    }
}

static string RecSig(IMajorRecordGetter rec) => rec.Registration.Name;

public static class Shape
{
    public static void Print(string name)
    {
        var asm = typeof(Mutagen.Bethesda.Fallout4.Quest).Assembly;
        foreach (var t in asm.GetTypes().Where(t => t.Name == name && t.IsPublic))
        {
            Console.WriteLine("## " + t.FullName);
            foreach (var p in t.GetProperties(System.Reflection.BindingFlags.Public | System.Reflection.BindingFlags.Instance | System.Reflection.BindingFlags.DeclaredOnly))
                Console.WriteLine($"  {p.PropertyType.Name}{(p.PropertyType.IsGenericType ? "<" + string.Join(",", p.PropertyType.GetGenericArguments().Select(a => a.Name)) + ">" : "")} {p.Name}");
            if (t.IsEnum) Console.WriteLine("  " + string.Join(", ", Enum.GetNames(t)));
            foreach (var n in t.GetNestedTypes().Where(n => n.IsEnum)) Console.WriteLine($"  enum {n.Name}: " + string.Join(", ", Enum.GetNames(n)));
        }
    }
}
