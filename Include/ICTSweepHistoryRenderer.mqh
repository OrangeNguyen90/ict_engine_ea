#ifndef ICT_SWEEP_HISTORY_RENDERER_MQH
#define ICT_SWEEP_HISTORY_RENDERER_MQH
#include "ICTSweepHistory.mqh"
#include "ICTSweepFocusRenderer.mqh"

input group "Chart sweep history / higher timeframe context (read-only)"
input bool Sweep_History_Enable=true;
input int Sweep_History_Bars=90; // Recent closed source candles AND maximum #1-to-#N span.
input int Sweep_History_Seed_Bars=360; // Earlier confirmed swing pools; 120..2000.
input bool Sweep_History_Show_HTF=true; // Mapped higher TFs, clipped to the chart's 90-bar window.
input int Sweep_History_Chart_Maximum=6; // Independent budget for the chart TF.
input int Sweep_History_HTF_Maximum=3; // Per higher TF; never consumes chart slots.

class CICTSweepHistoryCache
  {
public:
   string symbol;
   ENUM_TIMEFRAMES tf;
   datetime latest,retry_at;
   bool ready;
   MqlRates rates[];
   SICTSweepHistoryEvent events[];
   void Refresh(const string name,const ENUM_TIMEFRAMES frame,const datetime asof,
                const double tick,const SICTRangeConfig &c)
     {
      datetime bar=iTime(name,frame,1);
      if(symbol==name && tf==frame && bar==latest && ready) return;
      if(symbol==name && tf==frame && TimeCurrent()<retry_at) return;
      symbol=name; tf=frame; latest=bar; ready=false; retry_at=TimeCurrent()+5;
      ArrayResize(events,0); ArrayResize(rates,0);
      int needed=(int)MathMax(Sweep_History_Seed_Bars,Sweep_History_Bars+c.left+c.right+16);
      int available=Bars(name,frame)-1;
      if(available>0) needed=(int)MathMin(needed,available);
      if(!ICTCopyClosedAsOf(name,frame,asof,needed,rates)) return;
      ready=ICTBuildSweepHistory(name,frame,rates,ArraySize(rates),asof,Sweep_History_Bars,tick,c,events);
      if(ready) retry_at=0;
     }
  };
CICTSweepHistoryCache g_sweep_history_cache[3];
string g_sweep_history_body="";

string ICTSweepHistoryNeural(const SICTSweepHistoryEvent &v,const MqlRates &rates[])
  {
   if(!ML_Statistics_Enable) return "DNN: đã tắt";
   SICTSweepFocus focus; ZeroMemory(focus); focus.valid=true; focus.event=v.event;
   if(!ICTSweepFocusForecast(rates,ArraySize(rates),_Point,g_stat_model,g_stat_timeframe,focus))
      return "DNN: "+focus.forecast_reason;
   // Do not apply a validation result that became known after this event.
   bool verified=focus.forecast_calibrated && g_stat_model.test_end<v.event.bar_time &&
      g_stat_snapshot.beats_baseline && g_stat_snapshot.brier_dl<g_stat_snapshot.brier_baseline;
   int direction=ICTStatArgmax(focus.dl);
   string relation=(direction==2 ? "trung tính" : (direction==0 ? 1 : -1)==-v.event.side ? "thuận phản ứng sweep" : "ngược phản ứng sweep");
   return "DNN "+IRTimeframe(v.event.event_tf)+" +"+IntegerToString(g_stat_config.horizon)+" nến: "+
      ICTStatProbabilities(focus.dl)+" | "+relation+
      (verified ? " | qua kiểm định hướng giá" : " | tham khảo, chưa đủ kiểm định tại sự kiện")+
      "\nGhép ngữ cảnh với sweep/HTF; DNN OHLC chưa học nhãn sweep #2/#3, không phải xác suất sweep tiếp theo.";
  }

void ICTRenderSweepHistory(const string prefix,const string symbol,const ENUM_TIMEFRAMES chart,
                           const bool enabled,const SICTRangeConfig &c)
  {
   string keep[]; g_sweep_history_body="";
   if(!enabled || !Sweep_History_Enable) { IRReconcileLiquidityObjects(prefix,keep); return; }
   g_sweep_history_body="[SWEEP LIQUIDITY / LỊCH SỬ CHART]\n";
   if(Sweep_History_Bars<1 || Sweep_History_Bars>1000 || Sweep_History_Seed_Bars<120 ||
      Sweep_History_Seed_Bars>2000 || Sweep_History_Bars+c.left+c.right+16>2000 ||
      Sweep_History_Chart_Maximum<1 || Sweep_History_Chart_Maximum>12 ||
      Sweep_History_HTF_Maximum<1 || Sweep_History_HTF_Maximum>6)
     { g_sweep_history_body+="Kiểm tra Inputs Sweep_History\n"; IRReconcileLiquidityObjects(prefix,keep); return; }
   datetime asof=TimeCurrent(),oldest=iTime(symbol,chart,Sweep_History_Bars);
   if(oldest<=0) { g_sweep_history_body+="Chờ đủ nến chart\n"; IRReconcileLiquidityObjects(prefix,keep); return; }
   SICTTimeframes map;
   if(!ICTMapTimeframes(chart,ICT_MTF_AUTO,PERIOD_CURRENT,PERIOD_CURRENT,map))
     { g_sweep_history_body+="Khung chart chưa được hỗ trợ\n"; IRReconcileLiquidityObjects(prefix,keep); return; }
   if(c.ltf==chart && PeriodSeconds(c.mtf)>PeriodSeconds(chart)) map.mtf=c.mtf;
   if(c.ltf==chart && PeriodSeconds(c.htf)>PeriodSeconds(map.mtf)) map.htf=c.htf;
   ENUM_TIMEFRAMES frames[3]; frames[0]=chart; frames[1]=map.mtf; frames[2]=map.htf;
   double tick=SymbolInfoDouble(symbol,SYMBOL_TRADE_TICK_SIZE);
   int tiers=(Sweep_History_Show_HTF ? 3 : 1);
   for(int t=0;t<tiers;t++)
      if(frames[t]!=PERIOD_CURRENT && (t==0 || frames[t]!=frames[t-1]))
         g_sweep_history_cache[t].Refresh(symbol,frames[t],asof,tick,c);
   color background=(color)ChartGetInteger(0,CHART_COLOR_BACKGROUND);
   bool dark=ICTChartLuminance(background)<0.179;
   g_sweep_history_body+=IntegerToString(Sweep_History_Bars)+" nến mỗi TF; HTF nằm trong cửa sổ chart.\n";
   for(int t=0;t<tiers;t++)
     {
      ENUM_TIMEFRAMES tf=frames[t];
      if(tf==PERIOD_CURRENT || (t>0 && tf==frames[t-1])) continue;
      string role=(t==0 ? "CHART " : "HTF ")+IRTimeframe(tf);
      if(!g_sweep_history_cache[t].ready)
        { g_sweep_history_body+=role+": chờ lịch sử đóng đủ và hợp lệ\n"; continue; }
      int selected[];
      int found=ICTSweepHistorySelect(g_sweep_history_cache[t].events,oldest,asof,Sweep_History_Bars,
         ShowSweep1,ShowSweep2 && EnableMultiSweepAnalysis,ShowSweep3Plus && EnableMultiSweepAnalysis,
         t==0 ? Sweep_History_Chart_Maximum : Sweep_History_HTF_Maximum,selected);
      int second_count=0,more_count=0;
      for(int k=0;k<found;k++)
        { int number=g_sweep_history_cache[t].events[selected[k]].event.sweep_number;
          if(number==2) second_count++; else if(number>=3) more_count++; }
      g_sweep_history_body+=role+": "+IntegerToString(found)+" nhãn (#2: "+IntegerToString(second_count)+
         ", #3+: "+IntegerToString(more_count)+") | seed "+
         IntegerToString(ArraySize(g_sweep_history_cache[t].rates))+" nến\n";
      for(int k=0;k<found;k++)
        {
         SICTSweepHistoryEvent v=g_sweep_history_cache[t].events[selected[k]];
         SICTRangeLiquidityEvent e=v.event;
         string title="SWEEP LIQUIDITY #"+IntegerToString(e.sweep_number)+" "+(e.side>0 ? "BSL" : "SSL")+" | "+role;
         string details=title+" | CONFIRMED\nSwing pool bổ sung: "+e.pool_id+
            "\nLevel "+IRPrice(e.level)+" | wick "+IRPrice(e.wick)+
            "\nReclaim "+TimeToString(e.confirmed_at,TIME_DATE|TIME_MINUTES)+
            "\nTừ #1: "+IntegerToString(v.bars_from_first)+" nến "+IRTimeframe(tf)+
            " | từ lần trước: "+IntegerToString(v.bars_from_previous)+" nến";
         for(int h=t+1;h<tiers;h++)
           {
            if(frames[h]==PERIOD_CURRENT || !g_sweep_history_cache[h].ready) continue;
            int linked=ICTSweepHistoryContext(v,g_sweep_history_cache[h].events,oldest);
            if(linked<0) { details+="\n"+IRTimeframe(frames[h])+": chưa có sweep đóng trước sự kiện trong cửa sổ"; continue; }
            SICTRangeLiquidityEvent context=g_sweep_history_cache[h].events[linked].event;
            details+="\n"+IRTimeframe(frames[h])+" #"+IntegerToString(context.sweep_number)+
               (context.side==e.side ? " cùng phía" : " khác phía")+" | đóng "+TimeToString(context.confirmed_at,TIME_DATE|TIME_MINUTES);
           }
         string neural=ICTSweepHistoryNeural(v,g_sweep_history_cache[t].rates);
         details+="\n"+neural+"\nLớp quan sát riêng; giữ nguyên tín hiệu native, điểm và gate giao dịch.";
         if(k==0) g_sweep_history_body+=title+" | từ #1 "+IntegerToString(v.bars_from_first)+" nến\n"+neural+"\n";
         color ink=ICTChartReadableColor(e.side>0 ? clrCrimson : clrSeaGreen,background,dark);
         if(t>0) ink=ICTChartReadableColor(e.side>0 ? clrDarkOrange : clrRoyalBlue,background,dark);
         string id=prefix+IntegerToString((long)ICTStableHash(e.id)),label=id+"T",arrow=id+"A",line=id+"L";
         int index=ICTRateIndex(g_sweep_history_cache[t].rates,ArraySize(g_sweep_history_cache[t].rates),e.wick_time);
         double offset=MathMax(tick*8,ICTPriorATR(g_sweep_history_cache[t].rates,index)*0.25);
         string caption=title+(e.sweep_number>=2 ? " | "+IntegerToString(v.bars_from_first)+"/"+
            IntegerToString(Sweep_History_Bars)+" nến từ #1" : "");
         RMContextMarker(label,e.wick_time,e.wick+e.side*offset*(1+t),caption,ink);
         ICTChartLabelFont(label,(int)MathMax(8,MathMin(16,Sweep_Focus_Font_Size)));
         ObjectSetString(0,label,OBJPROP_TOOLTIP,details); IRKeepLiquidityObject(keep,label);
         if(ObjectFind(0,arrow)<0) ObjectCreate(0,arrow,OBJ_ARROW,0,e.wick_time,e.wick);
         ObjectMove(0,arrow,0,e.wick_time,e.wick);
         ObjectSetInteger(0,arrow,OBJPROP_ARROWCODE,e.side>0 ? 234 : 233);
         ObjectSetInteger(0,arrow,OBJPROP_ANCHOR,e.side>0 ? ANCHOR_BOTTOM : ANCHOR_TOP);
         ObjectSetInteger(0,arrow,OBJPROP_COLOR,ink); ObjectSetInteger(0,arrow,OBJPROP_WIDTH,1);
         ObjectSetInteger(0,arrow,OBJPROP_SELECTABLE,false); ObjectSetInteger(0,arrow,OBJPROP_HIDDEN,true);
         ObjectSetString(0,arrow,OBJPROP_TOOLTIP,details); IRKeepLiquidityObject(keep,arrow);
         datetime start=(v.previous_wick_time>0 ? v.previous_wick_time : v.pool_time);
         double price=(v.previous_wick_time>0 ? v.previous_wick : e.level);
         if(EnableSweepConnectionLine && start>=oldest && start<e.wick_time)
           {
            ICTSweepFocusLine(line,start,price,e.wick_time,e.wick,ink,1,t>0 ? STYLE_DOT : STYLE_DASH,details);
            IRKeepLiquidityObject(keep,line);
           }
        }
     }
   IRReconcileLiquidityObjects(prefix,keep);
  }
#endif
