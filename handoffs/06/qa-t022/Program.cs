using Microsoft.Data.SqlClient;
using System.Data;

try {
if(Environment.GetEnvironmentVariable("RUTTO_QA_WRITE")!="DEV_SYNTHETIC_ROLLBACK")
 throw new Exception("WRITE_GATE");
using var db = new SqlConnection(Environment.GetEnvironmentVariable("RUTTO_QA_CONNECTION"));
db.Open();
SqlCommand Cmd(string sql, params (string,object)[] args) {
 var c=new SqlCommand(sql,db){CommandTimeout=15};
 foreach(var (k,v) in args)c.Parameters.AddWithValue(k,v);
 return c;
}
object Scalar(string sql, params (string,object)[] args){using var c=Cmd(sql,args);return c.ExecuteScalar();}
void Exec(string sql, params (string,object)[] args){using var c=Cmd(sql,args);c.ExecuteNonQuery();}
void Check(bool x,string msg){if(!x)throw new Exception(msg);}
Check((string)Scalar("SELECT DB_NAME()")=="MarVirtualDb_Dev","DESTINATION");
string definition=(string)Scalar("SELECT OBJECT_DEFINITION(OBJECT_ID(N'RUTTO.Operacion_Viaje_Confirm'))");
string definitionHash=Convert.ToHexString(System.Security.Cryptography.SHA256.HashData(System.Text.Encoding.UTF8.GetBytes(definition))).ToLowerInvariant();
Check(definitionHash=="d9916d7fa052e54a50a37e2c4e537a31ae6024bb1b36b55c7583a0032d6487b5","PROCEDURE_VERSION_CHANGED");
Exec("SET NOCOUNT ON; SET XACT_ABORT ON; SET LOCK_TIMEOUT 2500;");
Guid RequiredId(string key) {
 if(!Guid.TryParse(Environment.GetEnvironmentVariable(key),out var id) || id==Guid.Empty)
  throw new Exception("QA_CONTEXT_REQUIRED");
 return id;
}
Guid company=RequiredId("RUTTO_QA_COMPANY_ID");
Guid user=RequiredId("RUTTO_QA_USER_ID");
Guid app=RequiredId("RUTTO_QA_APPLICATION_ID");
string qaUsername=Environment.GetEnvironmentVariable("RUTTO_QA_USERNAME") ?? throw new Exception("QA_USERNAME_REQUIRED");
Check(!string.IsNullOrWhiteSpace(qaUsername),"QA_USERNAME_REQUIRED");
using(var c=Cmd(@"SELECT COUNT_BIG(*) FROM security.UserCompanyApplications m
 JOIN security.Applications a ON a.Id=m.ApplicationId AND a.Code=N'RUTTO' AND a.IsActive=1
 JOIN security.ApplicationUsers au ON au.ApplicationId=a.Id AND au.UserId=m.UserId AND au.IsActive=1
 JOIN security.Users u ON u.Id=m.UserId AND u.IsActive=1 AND u.IsDeleted=0 AND u.IsBlocked=0 AND u.EmailActivated=1 AND u.SalesActivationStatus=1
 JOIN security.UserRoles ur ON ur.ApplicationId=a.Id AND ur.UserId=m.UserId
 JOIN security.Roles r ON r.Id=ur.RoleId AND r.ApplicationId=a.Id AND r.Name=N'Administrador'
 JOIN security.CompanyApplications ca ON ca.GeneralCompanyId=m.GeneralCompanyId AND ca.ApplicationId=a.Id AND ca.IsActive=1
 JOIN security.GeneralCompanies co ON co.Id=m.GeneralCompanyId AND co.IsActive=1
 WHERE m.IsActive=1 AND m.GeneralCompanyId=@c AND m.UserId=@u AND m.ApplicationId=@a
 AND (u.UserName=@qa OR u.Email=@qa)",("@c",company),("@u",user),("@a",app),("@qa",qaUsername))) {
 Check(Convert.ToInt64(c.ExecuteScalar())==1,"QA_CONTEXT_NOT_VERIFIED");
}
Exec("EXEC RUTTO.Catalog_RequireAdministrator @c,@u,@a",("@c",company),("@u",user),("@a",app));
string prefix="T022QA"+Guid.NewGuid().ToString("N")[..12];
var used=new List<string>();
Fixture Make(Guid co,string suffix){
 string tag=prefix+suffix; used.Add(tag);
 long op=Convert.ToInt64(Scalar(@"INSERT RUTTO.Operador(CompanyId,CodigoOperador,NombreCompleto,Activo) OUTPUT INSERTED.OperadorId VALUES(@c,@tag,@tag,1)",("@c",co),("@tag",tag)));
 long unit=Convert.ToInt64(Scalar(@"INSERT RUTTO.Unidad(CompanyId,CodigoUnidad,Placas,Activa) OUTPUT INSERTED.UnidadId VALUES(@c,@tag,@tag,1)",("@c",co),("@tag",tag)));
 long loc(string s)=>Convert.ToInt64(Scalar(@"INSERT RUTTO.Ubicacion(CompanyId,Nombre,Tipo,Latitud,Longitud,Activa) OUTPUT INSERTED.UbicacionId VALUES(@c,@tag,N'Patio',17.9,-102.1,1)",("@c",co),("@tag",tag+s)));
 var origin=loc("O");var dest=loc("D");
 long route=Convert.ToInt64(Scalar(@"INSERT RUTTO.Ruta(CompanyId,CodigoRuta,OrigenUbicacionId,DestinoUbicacionId,DistanciaEstimadaKm,DuracionEstimadaMinutos,Activa) OUTPUT INSERTED.RutaId VALUES(@c,@tag,@o,@d,10,30,1)",("@c",co),("@tag",tag),("@o",origin),("@d",dest)));
 return new(co,op,unit,route);
}
Guid MakeCompany(){
 var id=Guid.NewGuid();
 Exec("INSERT security.GeneralCompanies(Id,Code,Name,IsActive) VALUES(@id,@tag,@tag,1)",("@id",id),("@tag",prefix+"B"));
 return id;
}
var start=new DateTime(2040,1,15,10,0,0);
(string,string,bool) Confirm(Guid co, Fixture f) {
 using var c=Cmd(@"EXEC RUTTO.Operacion_Viaje_Confirm @c,@u,@a,@op,@un,@r,@s,@e",
 ("@c",co),("@u",user),("@a",app),("@op",f.Op),("@un",f.Unit),("@r",f.Route),("@s",start),("@e",start.AddMinutes(30)));
 using var r=c.ExecuteReader();var results=new List<string>();
 do {if(r.Read())results.Add(r.GetValue(0).ToString());else results.Add("");}while(r.NextResult());
 Check(results.Count==3,"UNEXPECTED_RESULTS");return(results[0],results[1],results[2] is "True" or "1");
}
int Count(Fixture f)=>Convert.ToInt32(Scalar(@"SELECT COUNT(*) FROM RUTTO.Jornada j JOIN RUTTO.Viaje v ON v.CompanyId=j.CompanyId AND v.JornadaId=j.JornadaId WHERE j.CompanyId=@c AND j.OperadorId=@o AND j.UnidadId=@u AND v.RutaId=@r",("@c",f.Company),("@o",f.Op),("@u",f.Unit),("@r",f.Route)));
void Begin()=>Exec("BEGIN TRANSACTION");
void Rollback(){Exec("IF XACT_STATE()<>0 ROLLBACK TRANSACTION");}
void CleanupCheck(){
 foreach(var tag in used){
  int n=Convert.ToInt32(Scalar(@"SELECT (SELECT COUNT(*) FROM RUTTO.Operador WHERE CodigoOperador=@t)+(SELECT COUNT(*) FROM RUTTO.Unidad WHERE CodigoUnidad=@t)+(SELECT COUNT(*) FROM RUTTO.Ruta WHERE CodigoRuta=@t)+(SELECT COUNT(*) FROM RUTTO.Ubicacion WHERE Nombre IN (@t+N'O',@t+N'D'))",("@t",tag)));
  Check(n==0,"FIXTURE_RESIDUE");
 }
 Check(Convert.ToInt32(Scalar("SELECT COUNT(*) FROM security.GeneralCompanies WHERE Code=@t",("@t",prefix+"B")))==0,"COMPANY_RESIDUE");
 Console.WriteLine("CLEANUP PASS: exact synthetic fixture tags and company absent");
}
try{
 Begin();var a=Make(company,"A");var first=Confirm(company,a);var second=Confirm(company,a);
 Check(first.Item3 && !second.Item3 && first.Item1==second.Item1 && first.Item2==second.Item2 && Count(a)==1,"IDEMPOTENCY");
 Console.WriteLine("IDEMPOTENCY PASS: first Created=true, replay Created=false, same Jornada/Viaje IDs, count=1");
 Rollback();CleanupCheck();
 Begin();a=Make(company,"C");var b=Make(MakeCompany(),"D");
 Check(Count(a)==0 && Count(b)==0,"PRECOUNT");
 try {Confirm(company,b);throw new Exception("CROSS_COMPANY_ACCEPTED");}
 catch(SqlException e) when(e.Number==52003){Console.WriteLine("ISOLATION PASS: foreign synthetic resources rejected 52003");}
 Check(Convert.ToInt32(Scalar("SELECT @@TRANCOUNT"))==0,"ROLLBACK_STATE");
 CleanupCheck();
 Begin();a=Make(company,"E");b=Make(MakeCompany(),"F");
 try {Confirm(b.Company,b);throw new Exception("UNAUTHORIZED_COMPANY_ACCEPTED");}
 catch(SqlException e) when(e.Number==52002){Console.WriteLine("ISOLATION PASS: unauthorized synthetic company rejected 52002");}
 Check(Convert.ToInt32(Scalar("SELECT @@TRANCOUNT"))==0,"ROLLBACK_STATE");CleanupCheck();
 Begin();a=Make(company,"G");b=Make(MakeCompany(),"H");first=Confirm(company,a);Check(Count(a)==1,"PRE_ROLLBACK");
 try {Confirm(company,b);throw new Exception("CROSS_COMPANY_ACCEPTED");}
 catch(SqlException e) when(e.Number==52003){}
 Check(Convert.ToInt32(Scalar("SELECT @@TRANCOUNT"))==0,"ROLLBACK_STATE");
 CleanupCheck();
 Console.WriteLine("ATOMICITY PARTIAL: enclosing transaction rolled back after rejected request; no failpoint between Jornada and Viaje inserts");
}finally{Rollback();CleanupCheck();}

IsolatedAtomicity();
void IsolatedAtomicity() {
 string source=(string)Scalar("SELECT OBJECT_DEFINITION(OBJECT_ID(N'RUTTO.Operacion_Viaje_Confirm'))");
 string hash=Convert.ToHexString(System.Security.Cryptography.SHA256.HashData(System.Text.Encoding.UTF8.GetBytes(source))).ToLowerInvariant();
 string ReplaceOnce(string s,string before,string after) {
  int pos=s.IndexOf(before,StringComparison.Ordinal);
  Check(pos>=0 && s.IndexOf(before,pos+before.Length,StringComparison.Ordinal)<0,"TRANSFORM_MISMATCH");
  return s[..pos]+after+s[(pos+before.Length)..];
 }
 string proc=System.Text.RegularExpressions.Regex.Replace(source,@"^\s*CREATE\s+(?:OR\s+ALTER\s+)?PROCEDURE\s+\[RUTTO\]\.\[Operacion_Viaje_Confirm\]", "CREATE PROCEDURE #T022QA_Confirm",System.Text.RegularExpressions.RegexOptions.IgnoreCase);
 Check(proc.StartsWith("CREATE PROCEDURE #T022QA_Confirm"),"PROC_HEADER");
 proc=ReplaceOnce(proc,"EXEC [RUTTO].[Catalog_RequireAdministrator] @CompanyId, @UserId, @ApplicationId;",
  "IF @CompanyId IS NULL OR @CompanyId<>@UserId OR @CompanyId<>@ApplicationId THROW 52999,N'SYNTHETIC_ONLY',1;");
 foreach(string name in new[]{"Operador","Unidad","Ruta","Jornada","Viaje"})
  proc=proc.Replace("[RUTTO].["+name+"]","#T022QA_"+name);
 proc=ReplaceOnce(proc,"N'RUTTO.Operacion.Viaje.'","N'T022QA.Isolated.'");
 proc=ReplaceOnce(proc,"SET @JornadaId = CONVERT(bigint, SCOPE_IDENTITY());",
  "SET @JornadaId = CONVERT(bigint, SCOPE_IDENTITY()); EXEC sys.sp_set_session_context @key=N'T022QA_Jornada', @value=@JornadaId;");
 Check(!proc.Contains("[RUTTO]",StringComparison.OrdinalIgnoreCase),"UNMAPPED_SCHEMA");
 Exec(@"CREATE TABLE #T022QA_Operador(CompanyId uniqueidentifier,OperadorId bigint,Activo bit);
 CREATE TABLE #T022QA_Unidad(CompanyId uniqueidentifier,UnidadId bigint,Activa bit);
 CREATE TABLE #T022QA_Ruta(CompanyId uniqueidentifier,RutaId bigint,Activa bit);
 CREATE TABLE #T022QA_Jornada(JornadaId bigint IDENTITY PRIMARY KEY,CompanyId uniqueidentifier,OperadorId bigint,UnidadId bigint,InicioEn datetime2(3),FinEn datetime2(3),Estado nvarchar(50));
 CREATE TABLE #T022QA_Viaje(ViajeId bigint IDENTITY PRIMARY KEY,CompanyId uniqueidentifier,JornadaId bigint,RutaId bigint,Estado nvarchar(50) CHECK(Estado<>N'Programado'),InicioProgramadoEn datetime2(3),FinProgramadoEn datetime2(3),InicioRealEn datetime2(3),FinRealEn datetime2(3));");
 var synthetic=Guid.NewGuid();
 Exec("INSERT #T022QA_Operador VALUES(@c,1,1); INSERT #T022QA_Unidad VALUES(@c,2,1); INSERT #T022QA_Ruta VALUES(@c,3,1);",("@c",synthetic));
 Exec(proc);
 try {
  using var c=Cmd("EXEC #T022QA_Confirm @c,@c,@c,1,2,3,@s,@e",("@c",synthetic),("@s",start),("@e",start.AddMinutes(30)));
  c.ExecuteNonQuery();throw new Exception("EXPECTED_CHECK_FAILURE");
 } catch(SqlException e) when(e.Number==547) {}
 int inserted=Convert.ToInt32(Scalar("SELECT CASE WHEN SESSION_CONTEXT(N'T022QA_Jornada') IS NULL THEN 0 ELSE 1 END"));
 int countJ=Convert.ToInt32(Scalar("SELECT COUNT(*) FROM #T022QA_Jornada"));
 int countV=Convert.ToInt32(Scalar("SELECT COUNT(*) FROM #T022QA_Viaje"));
 int trancount=Convert.ToInt32(Scalar("SELECT @@TRANCOUNT"));
 Check(inserted==1 && countJ==0 && countV==0 && trancount==0,"ISOLATED_ROLLBACK");
 Console.WriteLine("ATOMICITY ISOLATED COPY PASS: Jornada insert observed, Viaje CHECK raised 547, CATCH rollback, counts Jornada=0 Viaje=0, transaction=0");
 Console.WriteLine("SOURCE SHA256 UTF8 "+hash);
 Exec("EXEC sys.sp_set_session_context @key=N'T022QA_Jornada',@value=NULL");
}

} catch(SqlException e) { Console.WriteLine("SQL_ERROR "+e.Number); Environment.ExitCode=1; }
catch(Exception e) { Console.WriteLine("QA_ERROR "+e.GetType().Name); Environment.ExitCode=1; }

record Fixture(Guid Company,long Op,long Unit,long Route);
