#ifndef ICT_PD_ARRAY_FIXTURES_MQH
#define ICT_PD_ARRAY_FIXTURES_MQH
int PDMatrixOccurrences(const string text,const string needle)
  {
   int count=0,position=0;
   while((position=StringFind(text,needle,position))>=0) { count++; position+=StringLen(needle); }
   return count;
  }
void PDMatrixFixture(SICTRangeSnapshot &r,SICTUnifiedSnapshot &u)
  {
   ZeroMemory(r); ZeroMemory(u);
   r.valid=true; r.symbol="TEST"; r.as_of=100300; r.ltf=PERIOD_M5; r.mtf=PERIOD_H1;
   r.range.valid=true; r.range.id="RANGE"; r.range.low=90; r.range.high=110;
   r.range.midpoint=100; r.range.width=20; r.range.timeframe=PERIOD_D1;
   r.range.confirmed_at=90000; r.last_close=98; r.zone_count=14;
   for(int i=0;i<r.zone_count;i++)
     {
      r.zones[i].id="Z"+IntegerToString(i); r.zones[i].range_id=r.range.id;
      r.zones[i].type=(ENUM_IR_ZONE_TYPE)(i%3); r.zones[i].state=IR_FRESH;
      r.zones[i].direction=1; r.zones[i].timeframe=PERIOD_H1;
      r.zones[i].lower=94; r.zones[i].upper=96; r.zones[i].confirmed_at=99000;
     }
   u.valid=true; u.symbol=r.symbol; u.asof=r.as_of;
   u.frames.ltf=PERIOD_M5; u.frames.mtf=PERIOD_H1; u.frames.htf=PERIOD_D1;
   u.frames.status=ICT_MTF_FULL;
  }
void TestPDMatrixRowsAndFreshness()
  {
   SICTRangeSnapshot r; SICTUnifiedSnapshot u; PDMatrixFixture(r,u);
   string body=ICTPDMatrixBody(r,u,false,"TEST",PERIOD_M5,100300);
   Check("PD legacy displays twelve rows and reports two omitted",PDMatrixOccurrences(body,"RANGE | ")==12 &&
      StringFind(body,"12 / 14")>=0 && StringFind(body,"RANGE | BREAKER")>=0);
   r.zone_count=12; body=ICTPDMatrixBody(r,u,false,"TEST",PERIOD_M5,100300);
   Check("PD exact row cap does not claim truncation",PDMatrixOccurrences(body,"RANGE | ")==12 && StringFind(body,"12 /")<0);
   r.zone_count=4; body=ICTPDMatrixBody(r,u,true,"TEST",PERIOD_M5,100300);
   Check("PD spare MTF slots are available to fourth range row",PDMatrixOccurrences(body,"RANGE | ")==4);
   r.zones[1].state=IR_MITIGATED; r.zones[2].confirmed_at=100301; r.zones[3].range_id="OLD";
   body=ICTPDMatrixBody(r,u,false,"TEST",PERIOD_M5,100300);
   Check("PD excludes mitigated future and retired-range zones",PDMatrixOccurrences(body,"RANGE | ")==1);
   r.zones[0].state=IR_TOUCHED;
   Check("PD touched zone remains eligible",StringFind(ICTPDMatrixBody(r,u,false,"TEST",PERIOD_M5,100300),"RANGE | ")>=0);
   r.zones[0].timeframe=PERIOD_CURRENT;
   Check("PD implicit timeframe is excluded",StringFind(ICTPDMatrixBody(r,u,false,"TEST",PERIOD_M5,100300),"RANGE | ")<0);
   PDMatrixFixture(r,u);
   Check("PD stale snapshots cannot validate themselves",StringFind(ICTPDMatrixBody(r,u,true,"TEST",PERIOD_M5,100600),"RANGE | ")<0);
   Check("PD future snapshots are not current",StringFind(ICTPDMatrixBody(r,u,true,"TEST",PERIOD_M5,100000),"RANGE | ")<0);
   Check("PD different symbol is rejected",StringFind(ICTPDMatrixBody(r,u,true,"OTHER",PERIOD_M5,100300),"RANGE | ")<0);
   Check("PD different LTF is rejected even at same close",StringFind(ICTPDMatrixBody(r,u,true,"TEST",PERIOD_M15,100300),"RANGE | ")<0);
   Check("PD missing terminal close is not replaced by snapshot time",StringFind(ICTPDMatrixBody(r,u,true,"TEST",PERIOD_M5,0),"RANGE | ")<0);
   r.range.high=r.range.low;
   Check("PD malformed dealing range is withheld",StringFind(ICTPDMatrixBody(r,u,false,"TEST",PERIOD_M5,100300),"RANGE | ")<0);
   PDMatrixFixture(r,u);
   Check("PD fit is symmetric for bullish discount and bearish premium",ICTPDMatrixFit(r.range,1,94,96)=="ALIGNED" &&
      ICTPDMatrixFit(r.range,-1,104,106)=="ALIGNED" && ICTPDMatrixFit(r.range,1,104,106)=="COUNTER" &&
      ICTPDMatrixFit(r.range,-1,94,96)=="COUNTER");
   Check("PD equilibrium and outside remain distinct",ICTPDMatrixFit(r.range,1,99,101)=="EQUILIBRIUM" &&
      ICTPDMatrixFit(r.range,-1,111,113)=="OUTSIDE");
   Check("PD reversed bounds and missing direction are not aligned",ICTPDMatrixFit(r.range,1,96,94)=="N/A" &&
      ICTPDMatrixFit(r.range,0,94,96)=="NO DIRECTION");
   Check("PD matrix does not mutate native snapshot",r.range.valid && r.range.low==90 && r.range.high==110 &&
      r.range.midpoint==100 && r.zone_count==14 && r.zones[0].state==IR_FRESH);
  }
void TestPDMatrixMTF()
  {
   SICTRangeSnapshot r; SICTUnifiedSnapshot u; PDMatrixFixture(r,u); r.zone_count=0;
   u.tiers[1].timeframe=PERIOD_H1; u.tiers[1].closed_at=97200; u.tiers[1].fvg_ready=true;
   u.tiers[1].gap.status=SRMP_FVG_ACTIVE; u.tiers[1].gap.formed_time=90000;
   u.tiers[1].gap.lower=94; u.tiers[1].gap.upper=96; u.tiers[1].gap.direction=1;
   u.tiers[1].bpr_ready=true; u.tiers[1].bpr.state=ICT_BPR_CONFIRMED;
   u.tiers[1].bpr.confirmed_at=97200; u.tiers[1].bpr.lower=104;
   u.tiers[1].bpr.upper=106; u.tiers[1].bpr.direction=-1;
   u.ob_count=1; u.zones[0].life=ICT_OB_ACTIVE; u.zones[0].timeframe=PERIOD_H1;
   u.zones[0].ob.confirmation_time=97200; u.zones[0].ob.lower=94; u.zones[0].ob.upper=96;
   u.zones[0].ob.direction=1;
   string body=ICTPDMatrixBody(r,u,true,"TEST",PERIOD_M5,100300);
   Check("PD MTF displays confirmed FVG BPR and active OB",PDMatrixOccurrences(body,"MTF | ")==3 &&
      StringFind(body,"MTF | FVG")>=0 && StringFind(body,"MTF | BPR")>=0 && StringFind(body,"MTF | OB")>=0);
   Check("PD legacy never imports unified zones",StringFind(ICTPDMatrixBody(r,u,false,"TEST",PERIOD_M5,100300),"MTF | ")<0);
   Check("PD stale MTF rows are withheld",StringFind(ICTPDMatrixBody(r,u,true,"TEST",PERIOD_M5,100600),"MTF | ")<0);
   r.valid=false; body=ICTPDMatrixBody(r,u,true,"TEST",PERIOD_M5,100300);
   Check("PD current MTF without range reports no dealing range",PDMatrixOccurrences(body,"MTF | ")==3 &&
      PDMatrixOccurrences(body,"NO DEALING RANGE")==3 && StringFind(body," | Low ")<0);
   r.valid=true; u.tiers[1].gap.formed_time=97200; u.tiers[1].bpr.confirmed_at=100000;
   body=ICTPDMatrixBody(r,u,true,"TEST",PERIOD_M5,100300);
   Check("PD excludes arrays formed after their tier close",StringFind(body,"MTF | FVG")<0 &&
      StringFind(body,"MTF | BPR")<0 && StringFind(body,"MTF | OB")>=0);
   u.tiers[1].gap.formed_time=90000; u.tiers[1].bpr.confirmed_at=97200; u.tiers[1].closed_at=100301;
   Check("PD future tier is excluded",PDMatrixOccurrences(ICTPDMatrixBody(r,u,true,"TEST",PERIOD_M5,100300),"MTF | ")==1);
   u.tiers[1].closed_at=97200; u.tiers[1].timeframe=PERIOD_M15;
   Check("PD mislabelled tier is excluded",PDMatrixOccurrences(ICTPDMatrixBody(r,u,true,"TEST",PERIOD_M5,100300),"MTF | ")==1);
   u.tiers[1].timeframe=PERIOD_H1; u.tiers[1].gap.status=SRMP_FVG_FULLY_FILLED;
   u.tiers[1].bpr_ready=false; u.zones[0].life=ICT_OB_EXPIRED;
   Check("PD inactive arrays do not remain displayed",StringFind(ICTPDMatrixBody(r,u,true,"TEST",PERIOD_M5,100300),"MTF | ")<0);
  }
void TestPDMatrixDeep()
  {
   SICTAnalyticalContext c; SICTAnalyticalDeepState d; SICTStatSnapshot s;
   ZeroMemory(c); ZeroMemory(d); ZeroMemory(s);
   c.symbol="TEST"; c.ltf=PERIOD_M5; c.asof=100300;
   d.ready=true; d.validated=true; d.probability[0]=0.7; d.probability[1]=0.2; d.probability[2]=0.1;
   s.ready=true; s.calibrated=true; s.asof=100000; s.horizon=4;
   for(int i=0;i<3;i++) s.dl[i]=d.probability[i];
   string body=ICTPDMatrixDeepBody(c,d,s,PERIOD_M5,"TEST",PERIOD_M5,100300,"");
   Check("PD DNN reports current horizon and directional probabilities",StringFind(body,"H=4")>=0 &&
      StringFind(body,"70.0%")>=0 && StringFind(body,"Brier")>=0 && StringFind(body,"PD-array reaction")>=0);
   d.validated=false;
   Check("PD experimental DNN remains labelled",StringFind(ICTPDMatrixDeepBody(c,d,s,PERIOD_M5,"TEST",PERIOD_M5,100300,""),"THAM KHẢO")>=0);
   Check("PD wrong-symbol DNN is hidden",StringFind(ICTPDMatrixDeepBody(c,d,s,PERIOD_M5,"OTHER",PERIOD_M5,100300,""),"%")<0);
   Check("PD wrong-timeframe DNN is hidden",StringFind(ICTPDMatrixDeepBody(c,d,s,PERIOD_H1,"TEST",PERIOD_M5,100300,""),"%")<0);
   s.asof-=300;
   Check("PD stale forecast cannot use current analysis timestamp",StringFind(ICTPDMatrixDeepBody(c,d,s,PERIOD_M5,"TEST",PERIOD_M5,100300,""),"%")<0);
   s.asof+=600;
   Check("PD future forecast is hidden",StringFind(ICTPDMatrixDeepBody(c,d,s,PERIOD_M5,"TEST",PERIOD_M5,100300,""),"%")<0);
   s.asof=100000; s.dl[0]=0.6;
   Check("PD refreshed stat output cannot relabel an older deep result",StringFind(ICTPDMatrixDeepBody(c,d,s,PERIOD_M5,"TEST",PERIOD_M5,100300,""),"%")<0);
   s.dl[0]=0.7; s.calibrated=false;
   Check("PD uncalibrated forecast is hidden",StringFind(ICTPDMatrixDeepBody(c,d,s,PERIOD_M5,"TEST",PERIOD_M5,100300,""),"%")<0);
   s.calibrated=true; d.probability[0]=0.8; s.dl[0]=0.8;
   Check("PD malformed probability total is hidden",StringFind(ICTPDMatrixDeepBody(c,d,s,PERIOD_M5,"TEST",PERIOD_M5,100300,""),"%")<0);
   d.ready=false;
   Check("PD missing DNN retains current reason",StringFind(ICTPDMatrixDeepBody(c,d,s,PERIOD_M5,"TEST",PERIOD_M5,100300,"DL disabled"),"DL disabled")>=0);
  }
void RunICTPDArrayFixtures()
  { TestPDMatrixRowsAndFreshness(); TestPDMatrixMTF(); TestPDMatrixDeep(); }
#endif
