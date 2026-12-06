#ifndef ICT_PD_ARRAY_MATRIX_MQH
#define ICT_PD_ARRAY_MATRIX_MQH
#include "ICTAnalyticalConsensus.mqh"
#include "ICTDashboardVietnamese.mqh"

// Read-only presentation of already confirmed arrays. The caller supplies the
// latest closed LTF time independently of the snapshots being displayed.
string ICTPDMatrixTimeframe(const ENUM_TIMEFRAMES timeframe)
  {
   string text=EnumToString(timeframe);
   StringReplace(text,"PERIOD_","");
   return text;
  }
string ICTPDMatrixPrice(const double price)
  { return MathIsValidNumber(price) && price>0 ? DoubleToString(price,_Digits) : "N/A"; }
bool ICTPDMatrixRangeValid(const SICTDealingRange &range)
  {
   return range.valid && MathIsValidNumber(range.low) && MathIsValidNumber(range.high) &&
      MathIsValidNumber(range.midpoint) && range.low>0 && range.high>range.low &&
      range.midpoint>range.low && range.midpoint<range.high;
  }
string ICTPDMatrixPosition(const SICTDealingRange &range,const double lower,const double upper)
  {
   if(!ICTPDMatrixRangeValid(range) || !MathIsValidNumber(lower) || !MathIsValidNumber(upper) ||
      lower<=0 || upper<=lower) return "N/A";
   return ICTRangeLocation(range,lower+(upper-lower)*0.5);
  }
string ICTPDMatrixFit(const SICTDealingRange &range,const int direction,const double lower,const double upper)
  {
   if(!ICTPDMatrixRangeValid(range)) return "NO DEALING RANGE";
   string position=ICTPDMatrixPosition(range,lower,upper);
   if(position=="N/A" || position=="OUTSIDE" || position=="EQUILIBRIUM") return position;
   if(direction==1) return position=="DISCOUNT" ? "ALIGNED" : "COUNTER";
   if(direction==-1) return position=="PREMIUM" ? "ALIGNED" : "COUNTER";
   return "NO DIRECTION";
  }
string ICTPDMatrixDirection(const int direction)
  { return direction>0 ? "BULL" : direction<0 ? "BEAR" : "NEUTRAL"; }
void ICTPDMatrixAppendRow(string &body,int &rows,const int maximum,const string source,
                          const string family,const ENUM_TIMEFRAMES timeframe,const int direction,
                          const double lower,const double upper,const string state,
                          const SICTDealingRange &range)
  {
   if(!MathIsValidNumber(lower) || !MathIsValidNumber(upper) || lower<=0 || upper<=lower ||
      (direction!=1 && direction!=-1) || timeframe==PERIOD_CURRENT || PeriodSeconds(timeframe)<=0) return;
   if(rows<maximum)
      body+=source+" | "+family+" "+ICTPDMatrixTimeframe(timeframe)+" | "+ICTPDMatrixDirection(direction)+
         " | "+ICTPDMatrixPosition(range,lower,upper)+" | "+state+" | "+
         ICTPDMatrixFit(range,direction,lower,upper)+"\n";
   rows++; // Count eligible rows even when hidden, so truncation is explicit.
  }
bool ICTPDMatrixZoneReady(const SICTRangeZone &zone,const SICTRangeSnapshot &snapshot)
  {
   return zone.range_id==snapshot.range.id && (zone.state==IR_FRESH || zone.state==IR_TOUCHED) &&
      (int)zone.type>=0 && (int)zone.type<=2 && zone.confirmed_at>0 && zone.confirmed_at<=snapshot.as_of;
  }
string ICTPDMatrixBody(const SICTRangeSnapshot &range,const SICTUnifiedSnapshot &unified,
                       const bool use_unified,const string symbol,const ENUM_TIMEFRAMES ltf,const datetime asof)
  {
   string body="[MA TRẬN PREMIUM / DISCOUNT ARRAY]\n";
   bool clock_ready=symbol!="" && ltf!=PERIOD_CURRENT && PeriodSeconds(ltf)>0 && asof>0;
   bool range_ready=clock_ready && ICTRangeSnapshotReady(range,asof) && range.symbol==symbol && range.ltf==ltf &&
      ICTPDMatrixRangeValid(range.range) && range.range.confirmed_at>0 && range.range.confirmed_at<=asof;
   bool unified_ready=clock_ready && use_unified && unified.valid && unified.symbol==symbol &&
      unified.frames.ltf==ltf && unified.asof==asof;
   SICTDealingRange pd_range; ZeroMemory(pd_range);
   if(range_ready)
     {
      pd_range=range.range;
      body+="Dealing range "+ICTPDMatrixTimeframe(pd_range.timeframe)+" | Low "+ICTPDMatrixPrice(pd_range.low)+
         " | EQ "+ICTPDMatrixPrice(pd_range.midpoint)+" | High "+ICTPDMatrixPrice(pd_range.high)+
         " | Giá đóng "+ICTPDMatrixPrice(range.last_close)+" = "+
         (MathIsValidNumber(range.last_close) && range.last_close>0 ?
          ICTDashboardText(ICTRangeLocation(pd_range,range.last_close)) : "N/A")+"\n";
     }
   else body+="Dealing range: chưa có snapshot đồng bộ với nến LTF đóng\n";
   body+="Nguồn | Array / TF | Hướng | Vị trí | Trạng thái | PD fit\n";
   int rows=0,maximum=12,range_index=0;
   // Reserve the first three range rows before MTF context, then use any
   // remaining capacity for range rows. Legacy can therefore use all 12 slots.
   if(range_ready)
      for(;range_index<range.zone_count && range_index<ICT_RANGE_ZONES && rows<3;range_index++)
        {
         SICTRangeZone z=range.zones[range_index];
         if(!ICTPDMatrixZoneReady(z,range)) continue;
         ICTPDMatrixAppendRow(body,rows,maximum,"RANGE",ICTRangeZoneText(z.type),z.timeframe,z.direction,
            z.lower,z.upper,ICTRangeZoneStateText(z.state)+" Q"+IntegerToString(z.quality),pd_range);
        }
   if(unified_ready)
     {
      for(int i=0;i<3;i++)
        {
         SICTTierSnapshot t=unified.tiers[i];
         ENUM_TIMEFRAMES expected_tf=(i==0 ? unified.frames.ltf : i==1 ? unified.frames.mtf : unified.frames.htf);
         if(t.timeframe!=expected_tf || t.timeframe==PERIOD_CURRENT || t.closed_at<=0 || t.closed_at>asof) continue;
         if(t.fvg_ready && (t.gap.status==SRMP_FVG_ACTIVE || t.gap.status==SRMP_FVG_PARTIALLY_FILLED) &&
            t.gap.formed_time>0 && ICTBarClose(t.timeframe,t.gap.formed_time)<=t.closed_at)
            ICTPDMatrixAppendRow(body,rows,maximum,"MTF","FVG",t.timeframe,t.gap.direction,
               t.gap.lower,t.gap.upper,SRMPFVGStatusText(t.gap.status),pd_range);
         if(t.bpr_ready && t.bpr.state==ICT_BPR_CONFIRMED && t.bpr.confirmed_at>0 && t.bpr.confirmed_at<=t.closed_at)
            ICTPDMatrixAppendRow(body,rows,maximum,"MTF","BPR",t.timeframe,t.bpr.direction,
               t.bpr.lower,t.bpr.upper,"CONFIRMED",pd_range);
        }
      for(int i=0;i<unified.ob_count && i<ICT_SMART_OB_MAX;i++)
        {
         SICTStrongOrderBlock z=unified.zones[i];
         if(!ICTOBActive(z) || z.ob.confirmation_time<=0 || z.ob.confirmation_time>asof) continue;
         ICTPDMatrixAppendRow(body,rows,maximum,"MTF","OB",z.timeframe,z.ob.direction,
            z.ob.lower,z.ob.upper,ICTOBLifeText(z.life)+" Q"+IntegerToString(z.current_context_score),pd_range);
        }
     }
   if(range_ready)
      for(;range_index<range.zone_count && range_index<ICT_RANGE_ZONES;range_index++)
        {
         SICTRangeZone z=range.zones[range_index];
         if(!ICTPDMatrixZoneReady(z,range)) continue;
         ICTPDMatrixAppendRow(body,rows,maximum,"RANGE",ICTRangeZoneText(z.type),z.timeframe,z.direction,
            z.lower,z.upper,ICTRangeZoneStateText(z.state)+" Q"+IntegerToString(z.quality),pd_range);
        }
   if(rows==0) body+="Chưa có FVG / OB / Breaker / BPR hợp lệ trong snapshot hiện tại\n";
   if(rows>maximum) body+="Hiển thị 12 / "+IntegerToString(rows)+" vùng hợp lệ\n";
   body+="PD fit là quy tắc vị trí midpoint: bullish ở Discount, bearish ở Premium; không phải xác suất đảo chiều.\n";
   return body;
  }
string ICTPDMatrixDeepBody(const SICTAnalyticalContext &context,const SICTAnalyticalDeepState &deep,
                           const SICTStatSnapshot &stat,const ENUM_TIMEFRAMES model_tf,const string symbol,
                           const ENUM_TIMEFRAMES ltf,const datetime asof,const string reason)
  {
   bool context_ready=symbol!="" && asof>0 && ltf!=PERIOD_CURRENT && PeriodSeconds(ltf)>0 &&
      context.symbol==symbol && context.asof==asof && context.ltf==ltf;
   bool ready=context_ready && deep.ready && stat.ready && stat.calibrated && model_tf==ltf && stat.asof>0 &&
      ICTBarClose(ltf,stat.asof)==asof && stat.horizon>=1 && stat.horizon<=24;
   double total=0;
   for(int i=0;i<3;i++)
     {
      if(!MathIsValidNumber(deep.probability[i]) || deep.probability[i]<0 || deep.probability[i]>1 ||
         !MathIsValidNumber(stat.dl[i]) || MathAbs(stat.dl[i]-deep.probability[i])>0.000001) ready=false;
      total+=deep.probability[i];
     }
   if(!MathIsValidNumber(total) || MathAbs(total-1)>0.000001) ready=false;
   string body="DNN: "+(context_ready && !deep.ready && reason!="" ? reason :
                        "Chưa có output hợp lệ đồng bộ với snapshot LTF")+"\n";
   if(ready)
      body="DNN hướng giá sau H="+IntegerToString(stat.horizon)+" nến "+ICTPDMatrixTimeframe(model_tf)+
         ": tăng "+DoubleToString(deep.probability[0]*100,1)+"% | giảm "+DoubleToString(deep.probability[1]*100,1)+
         "% | ngang "+DoubleToString(deep.probability[2]*100,1)+"% | "+
         (deep.validated ? "đạt gate Brier/miền feature" : "THAM KHẢO, giảm trọng số")+"\n";
   return body+"DL hiện tại dự báo hướng close theo OHLC; chưa được huấn luyện cho PD-array reaction hoặc sweep #2.\n";
  }
#endif
