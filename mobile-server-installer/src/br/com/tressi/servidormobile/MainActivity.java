package br.com.tressi.servidormobile;
import android.app.Activity;
import android.app.AlertDialog;
import android.os.Bundle;
import android.os.Build;
import android.content.Intent;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.widget.*;
import android.view.View;
import java.util.Arrays;

public class MainActivity extends Activity {
    private LinearLayout panel;
    private TextView status;
    private boolean arm64;
    private static final String PERM = "com.termux.permission.RUN_COMMAND";
    @Override public void onCreate(Bundle b) {
        super.onCreate(b);
        arm64 = Arrays.asList(Build.SUPPORTED_ABIS).contains("arm64-v8a");
        ScrollView scroll = new ScrollView(this);
        panel = new LinearLayout(this);
        panel.setOrientation(LinearLayout.VERTICAL);
        int pad = (int)(20*getResources().getDisplayMetrics().density);
        panel.setPadding(pad,pad,pad,pad);
        scroll.addView(panel); setContentView(scroll);
        label("Servidor Mobile", 27);
        label("Preparador de ambiente • 0.2 beta", 16);
        label(Build.MANUFACTURER + " " + Build.MODEL + " | Android " + Build.VERSION.RELEASE + "\nABI: " + Arrays.toString(Build.SUPPORTED_ABIS), 15);
        label(arm64 ? "Perfil ARM64: ambiente Linux e preparação para runner." : "Perfil auxiliar: serviços leves; runner e compilação ARM32 não validados.", 16);
        status = label("", 15);
        button("Obter Termux oficial", () -> openUrl("https://f-droid.org/packages/com.termux/"));
        button("Obter Termux:Boot oficial (opcional)", () -> openUrl("https://f-droid.org/packages/com.termux.boot/"));
        button("Copiar instalação completa e abrir Termux", () -> {
            ((ClipboardManager)getSystemService(Context.CLIPBOARD_SERVICE)).setPrimaryClip(ClipData.newPlainText("Preparação servidor", command()));
            new AlertDialog.Builder(this).setTitle("Instalar dependências").setMessage("No Termux, aguarde o terminal ficar disponível, cole o comando copiado e pressione Enter. Não fecha o terminal durante a instalação.").setPositiveButton("Abrir Termux",(d,w)->openTermux()).setNegativeButton("Cancelar",null).show();
        });
        button("Preparação automática (Termux autorizado)", () -> {
            if (!installed("com.termux")) { toast("Instale o Termux primeiro."); return; }
            if (checkSelfPermission(PERM)!=PackageManager.PERMISSION_GRANTED) { requestPermissions(new String[]{PERM},100); return; }
            new AlertDialog.Builder(this).setTitle("Executar preparação").setMessage("Confirme que você habilitou allow-external-apps no Termux e concedeu acesso apenas a este instalador. A preparação instala pacotes no Termux, não registra runners nem habilita SSH externo.").setPositiveButton("Executar",(d,w)->runSetup()).setNegativeButton("Cancelar",null).show();
        });
        button("Abrir central de servidores", () -> openUrl("https://central-servidores-nexo.vercel.app"));
        button("Copiar diagnóstico para o Termux", () -> {
            String cmd = "date; uname -m; git --version; python --version; node --version; ssh -V; df -h; cat /proc/meminfo | head -n 3";
            ((ClipboardManager)getSystemService(Context.CLIPBOARD_SERVICE)).setPrimaryClip(ClipData.newPlainText("Diagnóstico",cmd));
            openTermux();
        });
        label("A instalação não exige root. SSH será instalado, mas não aberto à rede. O registro do GitHub, a chave SSH, o início automático e a ferramenta de compilação do A23 exigem etapas adicionais.",15);
    }
    @Override protected void onResume(){super.onResume(); if(status!=null) status.setText("Termux: "+(installed("com.termux")?"instalado":"ausente")+"\nTermux:Boot: "+(installed("com.termux.boot")?"instalado":"ausente"));}
    private String command(){
        String s="set -e; pkg update -y; pkg install -y git openssh python unzip curl nodejs; ";
        if(arm64) s+="pkg install -y proot-distro; ";
        s+="mkdir -p \"$HOME/.servidor-mobile\"; { date; uname -m; git --version; python --version; ssh -V; node --version; df -h \"$HOME\"; } > \"$HOME/.servidor-mobile/diagnostico.txt\" 2>&1; cat \"$HOME/.servidor-mobile/diagnostico.txt\"; printf '\\nPREPARACAO_BASE_OK\\n'";
        return s;
    }
    private void runSetup(){
        Intent i=new Intent("com.termux.RUN_COMMAND"); i.setClassName("com.termux","com.termux.app.RunCommandService");
        i.putExtra("com.termux.RUN_COMMAND_PATH","/data/data/com.termux/files/usr/bin/bash");
        i.putExtra("com.termux.RUN_COMMAND_ARGUMENTS",new String[]{"-lc",command()});
        i.putExtra("com.termux.RUN_COMMAND_WORKDIR","/data/data/com.termux/files/home");
        i.putExtra("com.termux.RUN_COMMAND_BACKGROUND",false);
        try { startService(i); toast("Solicitação enviada. Confira o resultado no Termux."); } catch(Exception e){toast("Use o método de copiar e colar ou revise a autorização do Termux.");}
    }
    private boolean installed(String pkg){try{getPackageManager().getPackageInfo(pkg,0);return true;}catch(Exception e){return false;}}
    private void openTermux(){Intent i=getPackageManager().getLaunchIntentForPackage("com.termux");if(i!=null)startActivity(i);else openUrl("https://f-droid.org/packages/com.termux/");}
    private void openUrl(String url){try{startActivity(new Intent(Intent.ACTION_VIEW,Uri.parse(url)));}catch(Exception e){toast("Não foi possível abrir o navegador.");}}
    private TextView label(String s,int size){TextView t=new TextView(this);t.setText(s);t.setTextSize(size);t.setPadding(0,8,0,14);panel.addView(t);return t;}
    private void button(String s,Runnable r){Button b=new Button(this);b.setText(s);b.setAllCaps(false);b.setOnClickListener(v->r.run());panel.addView(b);}
    private void toast(String s){Toast.makeText(this,s,Toast.LENGTH_LONG).show();}
}