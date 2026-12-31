using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.Globalization;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading.Tasks;
using System.Windows.Forms;
using System.Web.Script.Serialization;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;

class DuoPets:Form {
 [DllImport("user32.dll")] static extern bool SetProcessDPIAware();
 [DllImport("user32.dll")] static extern bool UpdateLayeredWindow(IntPtr w,IntPtr dest,ref Point p,ref Size s,IntPtr src,ref Point zero,uint key,ref Blend b,uint flags);
 [StructLayout(LayoutKind.Sequential,Pack=1)] struct Blend {public byte op,flags,alpha,format;}
 [DllImport("gdi32.dll")] static extern IntPtr CreateCompatibleDC(IntPtr dc);
 [DllImport("gdi32.dll")] static extern IntPtr SelectObject(IntPtr dc,IntPtr obj);
 [DllImport("gdi32.dll")] static extern bool DeleteDC(IntPtr dc);
 [DllImport("gdi32.dll")] static extern bool DeleteObject(IntPtr obj);
 [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr w,IntPtr after,int x,int y,int cx,int cy,int flags);
 [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr w,out Rect rect);
 [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr w);
 [DllImport("user32.dll")] static extern bool IsIconic(IntPtr w);
 [DllImport("user32.dll")] static extern IntPtr WindowFromPoint(Point point);
 [StructLayout(LayoutKind.Sequential)] struct Rect {public int l,t,r,b;}
 protected override CreateParams CreateParams{get{var cp=base.CreateParams;cp.ExStyle|=0x80000|0x80|0x08000000;return cp;}}
 protected override bool ShowWithoutActivation {get{return true;}}
 static readonly string root=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"DuoPets");
 static string FileAt(string name)=>Path.Combine(root,name);
 readonly JavaScriptSerializer json=new JavaScriptSerializer{MaxJsonLength=6000000};
 readonly WebView2 view=new WebView2(), edit=new WebView2();
 readonly Form editor=new Form{Text="两个人的桌角",StartPosition=FormStartPosition.CenterScreen,FormBorderStyle=FormBorderStyle.FixedDialog,MaximizeBox=false};
 readonly Timer timer=new Timer{Interval=30};
 readonly ContextMenuStrip menu=new ContextMenuStrip();
 readonly NotifyIcon tray=new NotifyIcon();
 readonly ToolStripMenuItem sizeMenu=new ToolStripMenuItem("大小"), levelMenu=new ToolStripMenuItem("显示");
 ToolStripItem peek;
 int size=2;bool desk,ready,busy,dragging,closing,loaded,failed;
 Point pos,home,lastMouse;IntPtr target,lastWindow;
 int nextPoll;
 double scale;
 int W=400,H=280;
 string pair="[\"\",\"\"]";
 static int Clamp(int v,int min,int max)=>Math.Max(min,Math.Min(max,v));
 static string N(double n)=>n.ToString("0.###",CultureInfo.InvariantCulture);
 static string Read(string name){
 using(var stream=typeof(DuoPets).Assembly.GetManifestResourceStream(name))
 using(var r=new StreamReader(stream))return r.ReadToEnd();
 }
 void Save(string name,string text){
 var path=FileAt(name);var tmp=path+".tmp";File.WriteAllText(tmp,text);
 if(File.Exists(path))File.Replace(tmp,path,null);else File.Move(tmp,path);
 }
 string Pair(string raw){
 var a=json.Deserialize<string[]>(raw);
 if(a==null||a.Length!=2)throw new InvalidDataException();
 foreach(var s in a)if(s==null||s.Length>2600000||(s!=""&&!s.StartsWith("data:image/png;base64,")))throw new InvalidDataException();
 return json.Serialize(a);
 }
 void Options(bool save){
 var screen=Screen.FromPoint(new Point(home.X+W/2,home.Y+H/2)).WorkingArea;
 int old=W;scale=(.6+.2*size)*DeviceDpi/96.0;W=(int)Math.Round(400*scale);H=(int)Math.Round(W*.7);
 home.X=Clamp(home.X+(old-W)/2,screen.Left,screen.Right-W);
 home.Y=Clamp(home.Y+(int)((old-W)*.6),screen.Top,screen.Bottom-H);
 target=IntPtr.Zero;pos=home;
 for(int i=0;i<3;i++)((ToolStripMenuItem)sizeMenu.DropDownItems[i]).Checked=i==size;
 for(int i=0;i<2;i++)((ToolStripMenuItem)levelMenu.DropDownItems[i]).Checked=(i==1)==desk;
 peek.Available=!desk;TopMost=!desk;
 if(desk)SetWindowPos(Handle,new IntPtr(1),0,0,0,0,19);
 if(ready)Run("if(perched)rest();updateMode("+Bool(desk)+")");
 if(save)try{Save("prefs",size.ToString()+Bool(desk));}catch{MessageBox.Show("设置未能保存。");}
 }
 static string Bool(bool v)=>v?"true":"false";
 void BuildMenu(){
 menu.Font=new Font("Microsoft YaHei UI",10);menu.ShowImageMargin=false;menu.ShowCheckMargin=true;
 menu.Items.Add("换头像…",null,(s,e)=>ShowEdit());
 for(int i=0;i<3;i++){int j=i;sizeMenu.DropDownItems.Add(new[]{"小","中","大"}[i],null,(s,e)=>{size=j;Options(true);});}
 levelMenu.DropDownItems.Add("始终置顶",null,(s,e)=>{desk=false;Options(true);});
 levelMenu.DropDownItems.Add("仅在桌面显示",null,(s,e)=>{desk=true;Options(true);});
 menu.Items.Add(sizeMenu);menu.Items.Add(levelMenu);menu.Items.Add(new ToolStripSeparator());
 int n=0;foreach(string name in new[]{"送玫瑰","头顶平衡伞","气呼呼追跑","错拍小舞步","蹭一蹭","打瞌睡"}){
 int j=n++;menu.Items.Add(name,null,(s,e)=>Run("play("+j+")"));}
 menu.Items.Add("趴着歇会儿",null,(s,e)=>Run("rest(true)"));
 peek=menu.Items.Add("去窗口探头",null,(s,e)=>Find(true));
 menu.Items.Add("暂停 / 继续",null,(s,e)=>Run("document.querySelector('#stop').click()"));
 menu.Items.Add("退出",null,(s,e)=>Close());
 tray.Text=Text;tray.Icon=Icon;tray.ContextMenuStrip=menu;tray.DoubleClick+=(s,e)=>ShowEdit();tray.Visible=true;
 }
 void ShowEdit(){if(!loaded)return;editor.Show();editor.WindowState=FormWindowState.Normal;editor.Activate();edit.Focus();edit.CoreWebView2.ExecuteScriptAsync("loadPair("+pair+")");}
 async void Run(string s){if(!ready||closing)return;try{await view.CoreWebView2.ExecuteScriptAsync(s);}catch{if(!closing)Fail();}}
 void Fail(){if(failed)return;failed=true;timer.Stop();MessageBox.Show("桌宠没能启动，请检查 Microsoft Edge WebView2 运行时，然后重新打开。","两个人的桌角");Close();}
 async Task Setup(WebView2 web,CoreWebView2Environment env,string page){
 await web.EnsureCoreWebView2Async(env);var core=web.CoreWebView2;
 core.Settings.AreDefaultContextMenusEnabled=false;core.Settings.AreDevToolsEnabled=false;core.Settings.IsZoomControlEnabled=false;
 core.Settings.AreBrowserAcceleratorKeysEnabled=false;core.NewWindowRequested+=(s,e)=>e.Handled=true;
 string origin="https://duopets.invalid/";
 core.NavigationStarting+=(s,e)=>{if(e.Uri!=origin+page)e.Cancel=true;};
 core.AddWebResourceRequestedFilter(origin+"*",CoreWebView2WebResourceContext.All);
 core.WebResourceRequested+=(s,e)=>{
 string name=e.Request.Uri==origin+page?page:e.Request.Uri==origin+"art.js"?"art.js":null;
 if(name==null){e.Response=env.CreateWebResourceResponse(null,404,"Not Found","");return;}
 string text=Read(name);
 if(name==page)text=text.Replace("webkit.messageHandlers","duoBridge.messageHandlers").Replace("<script src=\"art.js\">","<script>"+Read("windows.js")+"</script><script src=\"art.js\">").Replace("-apple-system","'Microsoft YaHei UI',sans-serif");
 e.Response=env.CreateWebResourceResponse(new MemoryStream(Encoding.UTF8.GetBytes(text)),200,"OK","Content-Type: "+(name==page?"text/html":"application/javascript")+"; charset=utf-8\r\nCache-Control: no-store");};
 core.WebMessageReceived+=(s,e)=>{
 if(e.Source!=origin+page||closing)return;
 var m=e.TryGetWebMessageAsString();
 if(web==edit){
 if(m=="edit"){loaded=true;if(!File.Exists(FileAt("pair.json")))ShowEdit();else core.ExecuteScriptAsync("loadPair("+pair+")");}
 else if(m.StartsWith("save")){try{string data=Pair(m.Substring(4));Save("pair.json",data);pair=data;editor.Hide();Run("wear("+pair+")");}catch{MessageBox.Show("头像保存失败，请换张图试试。");}}
 }else if(m=="ready"){ready=true;Run("updateMode("+Bool(desk)+");wear("+pair+");true");}
 else if(m=="home"){target=IntPtr.Zero;pos=home;}
 else if(m=="find")Find(false);
 };
 core.ProcessFailed+=(s,e)=>{if(!closing&&e.ProcessFailedKind==CoreWebView2ProcessFailedKind.RenderProcessExited)Fail();};
 core.Navigate(origin+page);
 }
 bool Attach(IntPtr w){
 Rect r;if(w==IntPtr.Zero||w==Handle||w==editor.Handle||!IsWindowVisible(w)||IsIconic(w)||!GetWindowRect(w,out r)||r.r-r.l<310||r.b-r.t<180)return false;
 int x=(r.l+r.r)/2;var area=Screen.FromPoint(new Point(x,r.t+20)).WorkingArea;
 if(r.t-area.Top<64*scale||r.t>=area.Bottom-15||x<area.Left+W/4||x>area.Right-W/4)return false;
 pos=new Point(x-W/2,r.t-(int)(180*scale)+5);target=w;return true;
 }
 void Find(bool manual){
 if(!desk&&!dragging&&Attach(lastWindow)){Run("paused=false;perch()");return;}
 if(manual)MessageBox.Show("把窗口往下挪一点，给脑袋留点空隙吧。",Text);
 else Run("play(Math.floor(Math.random()*5))");
 }
 void PaintFrame(string raw){
 if(raw==null||raw.Length<8||raw[0]!='"')return;
 using(var stream=new MemoryStream(Convert.FromBase64String(json.Deserialize<string>(raw))))
 using(var img=new Bitmap(stream))
 using(var premul=new Bitmap(W,H,PixelFormat.Format32bppPArgb)){
 using(var g=Graphics.FromImage(premul))g.DrawImage(img,0,0,W,H);
 var dc=CreateCompatibleDC(IntPtr.Zero);var h=premul.GetHbitmap(Color.FromArgb(0));var old=SelectObject(dc,h);
 try{var blend=new Blend{alpha=255,format=1};var zero=Point.Empty;var sz=new Size(W,H);
 if(!UpdateLayeredWindow(Handle,IntPtr.Zero,ref pos,ref sz,dc,ref zero,0,ref blend,2))throw new InvalidOperationException();}
 finally{SelectObject(dc,old);DeleteObject(h);DeleteDC(dc);}
 }}
 void MovePet(bool done){
 Point m=Cursor.Position;var b=Screen.FromPoint(m).Bounds;Point old=pos;
 pos=new Point(Clamp(pos.X+m.X-lastMouse.X,b.Left-(int)(84*scale),b.Right-(int)(316*scale)),
 Clamp(pos.Y+m.Y-lastMouse.Y,b.Top-(int)(115*scale),b.Bottom-(int)(245*scale)));
 lastMouse=m;home=pos;
 double k=1.5/scale;
 Run("moveToPet("+N((m.X-pos.X)*k-60)+","+N((m.Y-pos.Y)*k-120)+","+N((pos.X-old.X)*k)+","+N((pos.Y-old.Y)*k)+","+Bool(done)+")");
 if(done){dragging=false;Capture=false;}
 }
 async void Step(object sender,EventArgs e){
 if(busy||closing||!ready)return;
 busy=true;
 try{
 if(dragging)MovePet((Control.MouseButtons&MouseButtons.Left)==0);
 if(unchecked(Environment.TickCount-nextPoll)>=0){
 nextPoll=unchecked(Environment.TickCount+180);
 var front=GetForegroundWindow();if(front!=Handle&&front!=editor.Handle&&front!=host.Handle&&!menu.Visible&&front!=IntPtr.Zero)lastWindow=front;
 if(target!=IntPtr.Zero&&!Attach(target)){target=IntPtr.Zero;pos=home;Run("rest()");}
 }
 string raw=await view.CoreWebView2.ExecuteScriptAsync("tick("+W+")");
 if(!closing)PaintFrame(raw);
 }catch(Exception){if(!closing)Fail();}finally{busy=false;}
 }
 protected override void OnMouseDown(MouseEventArgs e){
 base.OnMouseDown(e);
 if(e.Button==MouseButtons.Right){menu.Show(Cursor.Position);return;}
 if(e.Button!=MouseButtons.Left)return;
 if(e.Clicks==2){ShowEdit();return;}
 dragging=true;Capture=true;target=IntPtr.Zero;home=pos;lastMouse=Cursor.Position;
 Run("liftAt("+N((double)e.X/W)+","+N((double)e.Y/H)+")");
 }
 protected override void OnMouseUp(MouseEventArgs e){base.OnMouseUp(e);if(dragging)MovePet(true);}
 readonly Form host=new Form{FormBorderStyle=FormBorderStyle.None,ShowInTaskbar=false,ClientSize=new Size(400,280)};
 protected override async void OnShown(EventArgs args){
 base.OnShown(args);
 try{
 Directory.CreateDirectory(root);
 try{pair=Pair(File.ReadAllText(FileAt("pair.json")));}catch{}
 try{string pref=File.ReadAllText(FileAt("prefs"));size=Clamp(pref[0]-'0',0,2);desk=pref.EndsWith("true");}catch{}
 BuildMenu();Options(false);lastWindow=GetForegroundWindow();nextPoll=Environment.TickCount;
 var env=await CoreWebView2Environment.CreateAsync(null,FileAt("WebView"));
 host.Controls.Add(view);view.Dock=DockStyle.Fill;
 host.StartPosition=FormStartPosition.Manual;host.Location=new Point(-30000,-30000);
 host.Opacity=0;host.Show();
 editor.ClientSize=new Size((int)Math.Ceiling(514*DeviceDpi/96.0),(int)Math.Ceiling(440*DeviceDpi/96.0));
 editor.Controls.Add(edit);edit.Dock=DockStyle.Fill;edit.AllowExternalDrop=true;
 editor.FormClosing+=(s,e)=>{if(!closing&&e.CloseReason==CloseReason.UserClosing){e.Cancel=true;editor.Hide();}};
 var handles=new[]{host.Handle,view.Handle,editor.Handle,edit.Handle};
 await Setup(view,env,"corner.html");await Setup(edit,env,"editor.html");
 timer.Tick+=Step;timer.Start();
 await Task.Delay(18000);if(!closing&&(!ready||!loaded))Fail();
 }catch(Exception){Fail();}
 }
 protected override void OnFormClosed(FormClosedEventArgs e){
 closing=true;timer.Stop();tray.Visible=false;tray.Dispose();host.Dispose();editor.Dispose();base.OnFormClosed(e);}
 DuoPets(){
 Text="两个人的桌角";FormBorderStyle=FormBorderStyle.None;StartPosition=FormStartPosition.Manual;ShowInTaskbar=false;
 var a=Screen.PrimaryScreen.WorkingArea;home=pos=new Point(a.Right-410,a.Bottom-290);Bounds=new Rectangle(home,new Size(W,H));
 }
 [STAThread] static void Main(){
 bool first;using(var mutex=new System.Threading.Mutex(true,"Local\\DuoPetsCornerDesktop",out first)){
 if(!first){MessageBox.Show("桌宠已经在运行啦，右键托盘图标可以换头像。");return;}
 SetProcessDPIAware();CultureInfo.CurrentCulture=CultureInfo.InvariantCulture;
 Application.EnableVisualStyles();Application.SetCompatibleTextRenderingDefault(false);Application.Run(new DuoPets());
 }}
}
