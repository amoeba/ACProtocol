#!/usr/bin/env bash
# Regenerates and compiles a checkout of Chorizite.ACProtocol, without Visual Studio.
#
#   chorizite-check.sh <checkout>
#
# Use a scratch clone, as this overwrites its generated files. Run it once before
# changing Chorizite.ACProtocol/protocol.xml: `git diff` should then be empty. Make the
# change, run it again, and `git diff` shows what the change does to the bindings.
#
# It uses Chorizite's own templates and generator. Only the helper that writes the files
# is replaced, as that one needs Visual Studio. Needs the .NET SDK and network access.
set -euo pipefail
repo=$(cd "$1" && pwd)
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_ROLL_FORWARD=Major
tfm=net$(dotnet --version | cut -d. -f1).0

dotnet tool install dotnet-t4 --version 3.0.0 --tool-path "$work/tools" >/dev/null
dotnet build "$repo/Chorizite.ACProtocol.SourceGen" -v q -clp:ErrorsOnly
mkdir "$work/run"; cd "$work/run"

cat > shim.ttinclude <<'E'
<#@ import namespace="System.IO"
#><#@ import namespace="System.Text"
#><#@ import namespace="System.Collections.Generic"
#><#+
class Manager {
  StringBuilder t; string dir, cur; int start; List<KeyValuePair<string,string>> f = new List<KeyValuePair<string,string>>();
  public static Manager Create(object host, StringBuilder t) { return new Manager { t = t, dir = System.Environment.GetEnvironmentVariable("TTDIR") }; }
  public void StartNewFile(string n) { EndBlock(); cur = n; start = t.Length; }
  public void EndBlock() { if (cur == null) return; f.Add(new KeyValuePair<string,string>(cur, t.ToString(start, t.Length - start))); cur = null; }
  public void Process(bool split) { EndBlock(); foreach (var k in f) File.WriteAllText(Path.GetFullPath(Path.Combine(dir, k.Key)), k.Value); }
}
#>
E
names=(Enums FragmentHandlers GameActionsEvents MessageTypes Types)
for n in "${names[@]}"; do
  sed -E 's#MultipleOutputHelper.ttinclude#shim.ttinclude#; /assembly name=/d' "$repo/Chorizite.ACProtocol/Templates/$n.tt" > "$n.tt"
  "$work/tools/t4" -c "Gen.$n" -o "$n.cs" "$n.tt"
  sed 's/public override void Initialize()/public new void Initialize()/' "$n.cs" > tmp && mv tmp "$n.cs"
done
{
  cat <<'E'
namespace Microsoft.VisualStudio.TextTemplating { public interface ITextTemplatingEngineHost { string ResolvePath(string p); void SetFileExtension(string e); } }
class H : Microsoft.VisualStudio.TextTemplating.ITextTemplatingEngineHost {
  public void SetFileExtension(string e) {}
  public string ResolvePath(string p) => System.IO.Path.GetFullPath(System.IO.Path.Combine(System.Environment.GetEnvironmentVariable("TTDIR"), p));
}
class P { static void Main() { var h = new H();
E
  for n in "${names[@]}"; do echo "new Gen.$n { Host = h }.TransformText();"; done
  echo '} }'
} > Main.cs
cat > runner.csproj <<E
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup><OutputType>Exe</OutputType><TargetFramework>$tfm</TargetFramework></PropertyGroup>
  <ItemGroup>
    <Reference Include="$repo/Chorizite.ACProtocol.SourceGen/bin/netstandard2.0/Chorizite.ACProtocol.SourceGen.dll" />
    <PackageReference Include="System.CodeDom" Version="9.0.0" />
  </ItemGroup>
</Project>
E
dotnet build -v q -clp:ErrorsOnly
TTDIR="$repo/Chorizite.ACProtocol/Templates" dotnet "bin/Debug/$tfm/runner.dll"
echo "Generated. Compiling the library:"
dotnet build "$repo/Chorizite.ACProtocol" -c Release 2>&1 | grep -E ' error |Warning\(s\)|Error\(s\)'
