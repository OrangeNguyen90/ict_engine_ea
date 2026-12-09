#ifndef ICT_SWEEP_HISTORY_MQH
#define ICT_SWEEP_HISTORY_MQH
#include "ICTSweepFocus.mqh"
#include "ICTTimeframeMapper.mqh"

// Additive, chart-only swing-pool history. Never feeds the native decision,
// range snapshot, journal, score or execution bridge.
#define ICT_SWEEP_HISTORY_MAX 128
struct SICTSweepHistoryEvent
  {
   SICTRangeLiquidityEvent event;
   datetime pool_time,first_confirmed,previous_wick_time;
   double previous_wick;
   int bars_from_first,bars_from_previous;
  };

bool ICTSweepHistoryPrefer(const SICTSweepHistoryEvent &a,const SICTSweepHistoryEvent &b)
  {
   // Reserve attention for repeated sweeps, then recency. Never let an old
   // H1 alignment or a flood of #1 observations hide all #2/#3 observations.
   bool repeated=a.event.sweep_number>=2,other=b.event.sweep_number>=2;
   if(repeated!=other) return repeated;
   if(a.event.confirmed_at!=b.event.confirmed_at) return a.event.confirmed_at>b.event.confirmed_at;
   if(a.event.sweep_number!=b.event.sweep_number) return a.event.sweep_number>b.event.sweep_number;
   return a.pool_time<b.pool_time;
  }

void ICTSweepHistoryKeep(SICTSweepHistoryEvent &out[],const SICTSweepHistoryEvent &v)
  {
   int size=ArraySize(out),worst=0;
   if(size<ICT_SWEEP_HISTORY_MAX) { ArrayResize(out,size+1); out[size]=v; return; }
   for(int i=1;i<size;i++) if(ICTSweepHistoryPrefer(out[worst],out[i])) worst=i;
   if(ICTSweepHistoryPrefer(v,out[worst])) out[worst]=v;
  }

bool ICTSweepHistoryVisible(const SICTSweepHistoryEvent &v,const datetime oldest,const datetime asof,
                            const int window,const bool show1,const bool show2,const bool show_more)
  {
   int number=v.event.sweep_number;
   return number>=1 && v.event.wick_time>=oldest && v.event.confirmed_at<=asof &&
      v.event.confirmed_at>v.event.bar_time && v.bars_from_first>=0 && v.bars_from_first<=window &&
      (number==1 ? show1 : number==2 ? show2 : show_more);
  }

// Chronological CLOSED source candles, including a seed prefix before the
// display window. A confirmed swing becomes observable only after right bars.
// Count trading candles (not elapsed seconds); use calendar closes for MN1.
bool ICTBuildSweepHistory(const string symbol,const ENUM_TIMEFRAMES tf,const MqlRates &rates[],
                          const int count,const datetime asof,const int window,const double tick,
                          const SICTRangeConfig &c,SICTSweepHistoryEvent &out[])
  {
   ArrayResize(out,0);
   if(symbol=="" || tf==PERIOD_CURRENT || PeriodSeconds(tf)<=0 || ArrayGetAsSeries(rates) ||
      count<1 || count>ArraySize(rates) || count>2000 || window<1 || window>1000 ||
      !MathIsValidNumber(tick) || tick<=0 || c.left<1 || c.right<1 || c.left>50 || c.right>50 ||
      c.sweep_min_bars<1 || c.sweep_validation_bars<1 || c.breakout_bars<2 ||
      !MathIsValidNumber(c.penetration_ticks) || c.penetration_ticks<0 ||
      !MathIsValidNumber(c.penetration_atr) || c.penetration_atr<0 ||
      !MathIsValidNumber(c.sweep_rejection_ticks) || c.sweep_rejection_ticks<0 ||
      !MathIsValidNumber(c.sweep_tolerance_ticks) || c.sweep_tolerance_ticks<0) return false;
   int n=ICTClosedPrefix(rates,count,tf,asof);
   if(n<window+c.left+c.right+16 || !SRMPValidDetectorRates(rates,n)) return false;
   datetime oldest=rates[n-window].time;
   for(int p=(int)MathMax(c.left,15);p+c.right+1<n;p++)
      for(int side=-1;side<=1;side+=2)
        {
         if(!SRMPConfirmedSwingAt(rates,p+c.right+1,p,c.left,c.right,side>0)) continue;
         double level=(side>0 ? rates[p].high : rates[p].low);
         datetime available=ICTBarClose(tf,rates[p+c.right].time);
         string pool=symbol+"|"+IntegerToString((int)tf)+"|SWING|"+
            IntegerToString((long)rates[p].time)+"|"+IntegerToString(side);
         SICTSweepSequence sequence;
         ICTSweepSequenceStart(sequence,pool,side,level,available);
         int first=-1,previous=-1;
         for(int i=p+c.right+1;i<n && sequence.valid;i++)
           {
            double penetration=MathMax(c.penetration_ticks*tick,c.penetration_atr*ICTPriorATR(rates,i));
            ICTSweepSequenceStep(sequence,rates[i],PeriodSeconds(tf),penetration+c.sweep_tolerance_ticks*tick,
               c.sweep_rejection_ticks*tick,c.sweep_min_bars,c.sweep_validation_bars,c.breakout_bars,
               ICTBarClose(tf,rates[i].time));
            if(sequence.count<1) continue;
            SICTSweepRecord e=sequence.events[sequence.count-1];
            if(e.status!=ICT_SWEEP_CONFIRMED || e.confirmed_at!=ICTBarClose(tf,rates[i].time)) continue;
            if(first<0) first=i;
            // Preserve the original ordinal; never relabel a late #4 as #2.
            if(e.event_time>=oldest && i-first<=window)
              {
               SICTSweepHistoryEvent v; ZeroMemory(v);
               v.pool_time=rates[p].time; v.first_confirmed=ICTBarClose(tf,rates[first].time);
               v.bars_from_first=i-first; v.bars_from_previous=(previous<0 ? 0 : i-previous);
               v.event.id=pool+"|"+IntegerToString(e.number);
               v.event.pool_id=pool; v.event.source_tf=tf; v.event.event_tf=tf;
               v.event.type=IR_EVENT_LIQUIDITY_SWEEP; v.event.membership=IR_OUTSIDE;
               v.event.side=side; v.event.sweep_number=e.number; v.event.level=level;
               v.event.wick_time=e.event_time; v.event.wick=e.extreme;
               v.event.bar_time=rates[i].time; v.event.confirmed_at=e.confirmed_at; v.event.close=rates[i].close;
               if(e.number>1)
                 { v.previous_wick_time=sequence.events[e.number-2].event_time;
                   v.previous_wick=sequence.events[e.number-2].extreme; }
               ICTSweepHistoryKeep(out,v);
              }
            previous=i;
           }
        }
   return true;
  }

int ICTSweepHistorySelect(const SICTSweepHistoryEvent &events[],const datetime oldest,const datetime asof,
                          const int window,const bool show1,const bool show2,const bool show_more,
                          const int maximum,int &selected[])
  {
   ArrayResize(selected,0);
   for(int slot=0;slot<maximum;slot++)
     {
      int best=-1;
      for(int i=0;i<ArraySize(events);i++)
        {
         if(!ICTSweepHistoryVisible(events[i],oldest,asof,window,show1,show2,show_more)) continue;
         bool duplicate=false;
         for(int j=0;j<ArraySize(selected);j++)
           {
            SICTRangeLiquidityEvent prior=events[selected[j]].event;
            if(prior.wick_time==events[i].event.wick_time && prior.side==events[i].event.side &&
               prior.event_tf==events[i].event.event_tf) { duplicate=true; break; }
           }
         if(!duplicate && (best<0 || ICTSweepHistoryPrefer(events[i],events[best]))) best=i;
        }
      if(best<0) break;
      ArrayResize(selected,slot+1); selected[slot]=best;
     }
   return ArraySize(selected);
  }

// Only an already-confirmed higher-TF observation can explain a chart event.
// No simultaneous/future HTF wick is promoted before its reclaim closes.
int ICTSweepHistoryContext(const SICTSweepHistoryEvent &event,const SICTSweepHistoryEvent &higher[],
                           const datetime oldest)
  {
   int best=-1;
   for(int i=0;i<ArraySize(higher);i++)
     {
      SICTRangeLiquidityEvent e=higher[i].event;
      if(PeriodSeconds(e.event_tf)<=PeriodSeconds(event.event.event_tf) || e.wick_time<oldest ||
         e.confirmed_at>event.event.confirmed_at) continue;
      if(best<0 || e.confirmed_at>higher[best].event.confirmed_at) best=i;
     }
   return best;
  }
#endif
