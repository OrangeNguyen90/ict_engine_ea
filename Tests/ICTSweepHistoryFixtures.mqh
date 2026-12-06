#ifndef ICT_SWEEP_HISTORY_FIXTURES_MQH
#define ICT_SWEEP_HISTORY_FIXTURES_MQH
void ICTSweepHistoryFixture(MqlRates &r[],SICTRangeConfig &c)
  {
   ICTDefaultRangeConfig(c); c.penetration_atr=0; c.penetration_ticks=1;
   ArrayResize(r,145);
   for(int i=0;i<145;i++)
     {
      MqlRates b; ZeroMemory(b); b.time=D'2026.10.01'+i*300;
      b.open=100; b.close=100; b.high=102; b.low=98; r[i]=b;
     }
   r[20].high=110; // Pool confirmed after bar 22, before the first excursion.
   r[40].high=111; r[80].high=111; r[130].high=111;
  }
int ICTSweepHistoryFixtureFind(const SICTSweepHistoryEvent &events[],const datetime pool,const int number)
  {
   for(int i=0;i<ArraySize(events);i++)
      if(events[i].pool_time==pool && events[i].event.sweep_number==number) return i;
   return -1;
  }
void RunICTSweepHistoryFixtures()
  {
   MqlRates r[]; SICTRangeConfig c; SICTSweepHistoryEvent events[];
   ICTSweepHistoryFixture(r,c);
   datetime asof=ICTBarClose(PERIOD_M5,r[144].time);
   Check("SWEEP HISTORY accepts independent chart TF without range snapshot",
      ICTBuildSweepHistory("TEST",PERIOD_M5,r,145,asof,90,0.01,c,events));
   int second=ICTSweepHistoryFixtureFind(events,r[20].time,2),third=ICTSweepHistoryFixtureFind(events,r[20].time,3);
   Check("SWEEP HISTORY retains #2 when #1 is before visible window",second>=0);
   Check("SWEEP HISTORY includes #3 exactly 90 candles from #1",third>=0);
   if(second<0 || third<0) return;
   Check("SWEEP HISTORY counts source bars from first and previous",
      events[second].bars_from_first==40 && events[third].bars_from_first==90 && events[third].bars_from_previous==50);
   Check("SWEEP HISTORY connection uses same pool previous wick",
      events[third].previous_wick_time==r[80].time && events[third].event.event_tf==PERIOD_M5);
   string stable=events[second].event.id;
   // A session closure changes timestamps, not the number of source candles.
   for(int i=60;i<145;i++) r[i].time+=2*86400;
   ICTBuildSweepHistory("TEST",PERIOD_M5,r,145,ICTBarClose(PERIOD_M5,r[144].time),90,0.01,c,events);
   second=ICTSweepHistoryFixtureFind(events,r[20].time,2); third=ICTSweepHistoryFixtureFind(events,r[20].time,3);
   Check("SWEEP HISTORY weekend gap preserves #2 ID and 90-bar #3",second>=0 && third>=0 &&
      events[second].event.id==stable && events[third].bars_from_first==90);
   ICTSweepHistoryFixture(r,c); r[130].high=102; r[131].high=111;
   ICTBuildSweepHistory("TEST",PERIOD_M5,r,145,asof,90,0.01,c,events);
   Check("SWEEP HISTORY excludes #3 at 91 bars, does not relabel it",
      ICTSweepHistoryFixtureFind(events,r[20].time,3)<0 && ICTSweepHistoryFixtureFind(events,r[20].time,2)>=0);
   ICTSweepHistoryFixture(r,c);
   // At this as-of, the third wick is still forming. Malformed future data
   // must not invalidate or influence earlier observations.
   r[140].high=0;
   ICTBuildSweepHistory("TEST",PERIOD_M5,r,145,r[130].time+150,90,0.01,c,events);
   Check("SWEEP HISTORY excludes forming candle and ignores future OHLC",
      ICTSweepHistoryFixtureFind(events,r[20].time,3)<0 && ICTSweepHistoryFixtureFind(events,r[20].time,2)>=0);
   ICTSweepHistoryFixture(r,c); r[81].high=112; r[82].high=112;
   ICTBuildSweepHistory("TEST",PERIOD_M5,r,145,asof,90,0.01,c,events);
   third=ICTSweepHistoryFixtureFind(events,r[20].time,3);
   Check("SWEEP HISTORY rejects repeated wicks before later-bar rearm",
      third>=0 && events[third].event.wick_time==r[130].time);
   ICTSweepHistoryFixture(r,c);
   r[60].close=112; r[60].high=113; r[61].close=112; r[61].high=113;
   ICTBuildSweepHistory("TEST",PERIOD_M5,r,145,asof,90,0.01,c,events);
   Check("SWEEP HISTORY invalidated pool cannot emit later #2",
      ICTSweepHistoryFixtureFind(events,r[20].time,2)<0);
   ICTSweepHistoryFixture(r,c);
   for(int i=0;i<145;i++)
     {
      double high=r[i].high; r[i].high=200-r[i].low; r[i].low=200-high;
      r[i].open=200-r[i].open; r[i].close=200-r[i].close;
     }
   ICTBuildSweepHistory("TEST",PERIOD_M5,r,145,asof,90,0.01,c,events);
   third=ICTSweepHistoryFixtureFind(events,r[20].time,3);
   Check("SWEEP HISTORY mirrored SSL triple sweep",third>=0 && events[third].event.side==-1);
   ICTSweepHistoryFixture(r,c);
   MqlDateTime month; ZeroMemory(month); month.year=2014; month.mon=1; month.day=1;
   for(int i=0;i<145;i++)
     { r[i].time=StructToTime(month); if(month.mon==12) { month.mon=1; month.year++; } else month.mon++; }
   ICTBuildSweepHistory("TEST",PERIOD_MN1,r,145,ICTBarClose(PERIOD_MN1,r[144].time),90,0.01,c,events);
   third=ICTSweepHistoryFixtureFind(events,r[20].time,3);
   Check("SWEEP HISTORY MN1 confirms at calendar month boundary",third>=0 &&
      events[third].event.confirmed_at==ICTBarClose(PERIOD_MN1,r[130].time) && events[third].bars_from_first==90);

   ICTSweepHistoryFixture(r,c);
   ICTBuildSweepHistory("TEST",PERIOD_M5,r,145,asof,90,0.01,c,events);
   int selected[];
   Check("SWEEP HISTORY one-slot budget prioritizes recent repeated sweep",
      ICTSweepHistorySelect(events,r[55].time,asof,90,true,true,true,1,selected)==1 &&
      events[selected[0]].event.sweep_number==3);
   Check("SWEEP HISTORY #2 toggle works independently of #3",
      ICTSweepHistorySelect(events,r[55].time,asof,90,false,true,false,6,selected)==1 &&
      events[selected[0]].event.sweep_number==2);
   Check("SWEEP HISTORY all display toggles clear selection",
      ICTSweepHistorySelect(events,r[55].time,asof,90,false,false,false,6,selected)==0);
   SICTSweepHistoryEvent higher[]; ArrayResize(higher,2); higher[0]=events[0]; higher[1]=events[0];
   higher[0].event.event_tf=PERIOD_H1; higher[1].event.event_tf=PERIOD_H1;
   higher[0].event.confirmed_at=events[0].event.confirmed_at;
   higher[1].event.confirmed_at=events[0].event.confirmed_at+3600;
   Check("SWEEP HISTORY HTF context excludes future reclaim",
      ICTSweepHistoryContext(events[0],higher,r[55].time)==0);
   higher[0].event.event_tf=PERIOD_M1;
   Check("SWEEP HISTORY lower TF cannot masquerade as HTF context",
      ICTSweepHistoryContext(events[0],higher,r[55].time)<0);
   r[60].time=r[59].time;
   Check("SWEEP HISTORY invalid closed data clears cached results",
      !ICTBuildSweepHistory("TEST",PERIOD_M5,r,145,asof,90,0.01,c,events) && ArraySize(events)==0);

   SICTRangeSnapshot s; ZeroMemory(s); s.sweep_event_count=2;
   for(int i=0;i<2;i++)
     { s.sweep_events[i].pool_id="pool"; s.sweep_events[i].side=1;
       s.sweep_events[i].number=i+1; s.sweep_events[i].status=ICT_SWEEP_CONFIRMED; }
   Check("SWEEP native unknown spacing cannot pass horizon",!ICTSweepSecondWithinWindow(s,"pool",1,2,90));
   s.sweep_events[1].bars_after_previous=90;
   Check("SWEEP native spacing 90 passes horizon",ICTSweepSecondWithinWindow(s,"pool",1,2,90));
   s.sweep_events[1].bars_after_previous=91;
   Check("SWEEP native spacing 91 fails horizon",!ICTSweepSecondWithinWindow(s,"pool",1,2,90));
  }
#endif
