library fileoff;

{ Important note about DLL memory management: ShareMem must be the
  first unit in your library's USES clause AND your project's (select
  Project-View Source) USES clause if your DLL exports any procedures or
  functions that pass strings as parameters or function results. This
  applies to all strings passed to and from your DLL--even those that
  are nested in records and classes. ShareMem is the interface unit to
  the BORLNDMM.DLL shared memory manager, which must be deployed along
  with your DLL. To avoid using BORLNDMM.DLL, pass string information
  using PChar or ShortString parameters. }

uses
  SysUtils,
  Classes,
  windows,
  Dialogs,
  Graphics,
  ShellAPI,
  ShlObj;

{$R *.res}

function GetWindowsDir: string;
var
p : PChar;
begin
GetMem(p, MAX_PATH);
result := '';
if GetWindowsDirectory(p, MAX_PATH) > 0 then
result := string(p);
FreeMem(p);
end;


function GetAssociatedIcon(const AExtension: string; ASmall: Boolean): HIcon;
var
  Info: TSHFileInfo;
  Flags: Cardinal;
begin
  if ASmall then
    Flags := SHGFI_ICON or SHGFI_SMALLICON or SHGFI_USEFILEATTRIBUTES
  else
    Flags := SHGFI_ICON or SHGFI_LARGEICON or SHGFI_USEFILEATTRIBUTES;

  SHGetFileInfo(PChar(AExtension), FILE_ATTRIBUTE_NORMAL, Info,  SizeOf(TSHFileInfo), Flags);
  Result := Info.hIcon;
end;


function micon(const sti:pchar):pchar; stdcall;
//(var st: AnsiString): integer;   stdcall;
var
xIcon : TIcon;
Dir: array[0..MAX_PATH - 1] of char;
stin,stout:string;
ext : string;


begin
stin:=sti;

if stin='' then begin result:=''; exit; end;

 GetTempPath(SizeOf(Dir),Dir);
 stin:=trim(stin);
 ext:=ExtractFileExt(stin);
 ext:=copy(ext,2,Length(ext)-1);
 stout:=Dir+ext+'tmp.ico';
//ShowMessage(stout);
{     ShowMessage('Диск с файлом - ' +
      ExtractFileDrive(s) + #10#13 +
      'Путь к файлу - ' + ExtractFilePath(s) + #10#13 +
      'Директория с файлом - ' + ExtractFileDir(s) + #10#13 +
      'Имя файла - ' + ExtractFileName(s) + #10#13 +
      'Расширение файла - ' +  ext + #10#13 +
      'Полное имя файла - ' + s);  {}

 xIcon := TIcon.Create;
 xIcon.Handle:=GetAssociatedIcon(stin,false);;
 xIcon.SaveToFile(stout);
 xIcon.Free;
result:=pchar(stout+#0);
end;


function runshell(const st: pchar): Integer; stdcall;
var
  str:string;
  pApplicationName: pchar;
  pCommandLine: PChar;
  pProcessInformation: TProcessInformation;
  pStartupInfo: TStartupInfo;

  pApp:string;

begin


if FileGetAttr(st)=-1 then begin result:=-1; exit; end;
if FileGetAttr(st)and faDirectory <> 0 then begin

     pApp:=GetWindowsDir+'\explorer.exe';
     pApplicationName:=pchar(pApp);
     str:=st;
     str:=' '+str;
     pCommandLine:=pchar(str);
     FillChar(pStartupInfo,SizeOf(pStartupInfo),0);
     FillChar(pProcessInformation,SizeOf(pProcessInformation),0);
     result:=integer(CreateProcess(pApplicationName,pCommandLine,nil,nil,false,0,nil,nil,pStartupInfo,pProcessInformation));
     exit;
end;
if FileExists(st) then result:=ShellExecute(0,'open',st,nil,nil,SW_SHOWDEFAULT)
else result:=-1;


end;

var
 oldfn : string;

function filecpy(const pfilein, pfileout: pchar): pchar;  stdcall;
var
 s,s1,s2:string;
 bo:boolean;
 filein, fileout: string;
begin
filein  := pfilein;
filein:=trim(filein);
fileout := pfileout;
fileout:=trim(fileout);
//ShowMessage(filein);
//ShowMessage(fileout);
  if FileExists(filein) then begin
    s := ExpandFileName(filein);
{    ShowMessage(fileout);
    ShowMessage('Диск с файлом - ' +
      ExtractFileDrive(s) + #10#13 +
      'Путь к файлу - ' + ExtractFilePath(s) + #10#13 +
      'Директория с файлом - ' + ExtractFileDir(s) + #10#13 +
      'Имя файла - ' + ExtractFileName(s) + #10#13 +
      'Расширение файла - ' + ExtractFileExt(s) + #10#13 +
      'Полное имя файла - ' + s);{}
      s1:=filein;
   if ExtractFileExt(fileout)=''
           then s2:=fileout+ExtractFileExt(s)
           else s2:=fileout;
      bo:=CopyFile(PChar(s1),PChar(s2),false);
      oldfn:=ExtractFileName(filein);
      s2:=ExtractFileName(s2);
      if bo then result:=PChar(s2) else begin result:=''; oldfn:=''; exit; end;
  end else begin
     oldfn:='';
     result:='';
  end;
end;

function oldfilename: pchar; stdcall;
begin
result:=pchar(oldfn);
end;


function CopyDir(const pfromDir, ptoDir: pchar): integer;  stdcall;
var
  fos: TSHFileOpStruct;
  fromDir, toDir: string;
begin
fromDir := pfromDir;
toDir   := ptoDir;
  ZeroMemory(@fos, SizeOf(fos));
  with fos do
  begin
    wFunc  := FO_COPY;
    fFlags := FOF_FILESONLY;
    pFrom  := PChar(fromDir + #0);
    pTo    := PChar(toDir)
  end;
  Result := (ShFileOperation(fos));
end;


function MoveDir(const pfromDir, ptoDir: pchar): integer;    stdcall;
var
  fos: TSHFileOpStruct;
  fromDir, toDir: string;
begin
fromDir := pfromDir;
toDir   := ptoDir;

  ZeroMemory(@fos, SizeOf(fos));
  with fos do
  begin
    wFunc  := FO_MOVE;
    fFlags := FOF_FILESONLY;
    pFrom  := PChar(fromDir + #0);
    pTo    := PChar(toDir) 
  end;
  Result := (ShFileOperation(fos));
end;

function DelDir(const pdir: pchar): integer;          stdcall;
var 
  fos: TSHFileOpStruct;
  dir: string;
begin
dir := pdir;
  ZeroMemory(@fos, SizeOf(fos));
  with fos do 
  begin
    wFunc  := FO_DELETE;
    fFlags := FOF_ALLOWUNDO or FOF_NOCONFIRMATION 	;
    //FOF_SIMPLEPROGRESS;
//     or FOF_SILENT;
    //FOF_SILENT or FOF_NOCONFIRMATION;
    pFrom  := PChar(dir + #0);
  end;
  Result := (ShFileOperation(fos)); 
end;

function getdocumpath:pchar  ; stdcall;  // путь к папке мои документы
var
  s: PChar;
  p: PItemIDList;
begin
  s := StrAlloc(128);
  p := nil;
  SHGetSpecialFolderLocation(0, CSIDL_PERSONAL, p);
  SHGetPathFromIDList(p, s);
 result:=s;
end;

exports

  micon,runshell,oldfilename,filecpy,DelDir,MoveDir,CopyDir,getdocumpath;

begin
oldfn:='';
end.




