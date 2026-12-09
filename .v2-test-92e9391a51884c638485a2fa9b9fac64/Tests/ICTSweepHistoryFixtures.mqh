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
void RunICTSweepSpacingFixtures()
  {
   MqlRates rates[]; SICTRangeConfig c; ICTSweepHistoryFixture(rates,c);
   SICTSweepSequence sequence; ICTSweepSequenceStart(sequence,"POOL",1,110,rates[40].time);
   for(int i=40;i<=43;i++)
     {
      if(i>=42) rates[i].high=111;
      ICTSweepSequenceStep(sequence,rates[i],300,0.01,0.03,2,3,2);
      if(i==42) Check("SWEEP minimum two bars rearms but cannot sweep on rearm candle",sequence.count==1 && sequence.armed);
     }
   Check("SWEEP next independent candle records exact three-bar spacing",
      sequence.count==2 && sequence.events[1].bars_after_previous==3);
   ICTSweepSequenceStep(sequence,rates[43],300,0.01,0.03,2,3,2);
   Check("SWEEP duplicate bar cannot advance count or spacing",sequence.count==2 && sequence.bars_after_confirmation==0);

   // Wick at 89, reclaim at 90: count to confirmation, not wick or clock.
   ICTSweepHistoryFixture(rates,c); rates[80].high=102; rates[129].high=112; rates[129].close=111;
   SICTSweepHistoryEvent events[];
   ICTBuildSweepHistory("TEST",PERIOD_M5,rates,145,ICTBarClose(PERIOD_M5,rates[144].time),90,0.01,c,events);
   int second=ICTSweepHistoryFixtureFind(events,rates[20].time,2);
   Check("SWEEP delayed reclaim at 90 includes wick from bar 89",second>=0 &&
      events[second].bars_from_first==90 && events[second].event.wick_time==rates[129].time);
   ICTSweepHistoryFixture(rates,c); rates[80].high=102; rates[130].high=112; rates[130].close=111;
   ICTBuildSweepHistory("TEST",PERIOD_M5,rates,145,ICTBarClose(PERIOD_M5,rates[144].time),90,0.01,c,events);
   Check("SWEEP wick at 90 cannot pass when reclaim closes at 91",ICTSweepHistoryFixtureFind(events,rates[20].time,2)<0);

   SICTRangeSnapshot s; ZeroMemory(s); s.sweep_event_count=3;
   for(int i=0;i<3;i++)
     { s.sweep_events[i].pool_id="POOL"; s.sweep_events[i].side=1; s.sweep_events[i].number=i+1;
       s.sweep_events[i].status=ICT_SWEEP_CONFIRMED; }
   s.sweep_events[1].bars_after_previous=40; s.sweep_events[2].bars_after_previous=50;
   Check("SWEEP native #3 at 90 sums #1-to-#2 and #2-to-#3",ICTSweepBarsFromFirst(s,"POOL",1,3)==90 &&
      ICTSweepSecondWithinWindow(s,"POOL",1,3,90));
   s.sweep_events[2].bars_after_previous=51;
   Check("SWEEP native #3 at 91 fails despite short last interval",!ICTSweepSecondWithinWindow(s,"POOL",1,3,90));
   s.sweep_events[1].side=-1;
   Check("SWEEP native spacing cannot mix pool sides",ICTSweepBarsFromFirst(s,"POOL",1,3)<0);
   s.sweep_events[1].side=1; s.sweep_events[1].status=ICT_SWEEP_CANDIDATE;
   Check("SWEEP native #3 requires confirmed preceding sweeps",ICTSweepBarsFromFirst(s,"POOL",1,3)<0);
  }

void RunICTSweepNativeDisplayFixtures()
  {
   MqlRates rates[]; SICTRangeConfig c; ICTSweepHistoryFixture(rates,c);
   SICTRangeSnapshot s; ZeroMemory(s); s.ltf=PERIOD_M5; s.as_of=ICTBarClose(PERIOD_M5,rates[144].time);
   s.liquidity_event_count=3;
   for(int i=0;i<3;i++)
     {
      s.liquidity_events[i].pool_id="MINOR_HIGH"; s.liquidity_events[i].side=1;
      s.liquidity_events[i].type=IR_EVENT_LIQUIDITY_SWEEP; s.liquidity_events[i].event_tf=PERIOD_M5;
      s.liquidity_events[i].sweep_number=i+1; s.liquidity_events[i].level=110;
      int bar=(i==0 ? 40 : i==1 ? 80 : 130);
      s.liquidity_events[i].bar_time=rates[bar].time;
      s.liquidity_events[i].confirmed_at=ICTBarClose(PERIOD_M5,rates[bar].time);
     }
   int first=ICTSweepLiquidityFirstIndex(s,s.liquidity_events[1]);
   Check("SWEEP non-boundary #2 finds native #1 without boundary sequence",
      s.sweep_event_count==0 && first==0);
   Check("SWEEP non-boundary #2 measures actual closed bars",ICTSweepClosedBarDistance(rates,145,s.ltf,
      s.liquidity_events[0].confirmed_at,s.liquidity_events[1].confirmed_at)==40);
   Check("SWEEP non-boundary #3 finds original #1",ICTSweepLiquidityFirstIndex(s,s.liquidity_events[2])==0 &&
      ICTSweepClosedBarDistance(rates,145,s.ltf,s.liquidity_events[0].confirmed_at,s.liquidity_events[2].confirmed_at)==90);
   for(int i=60;i<145;i++) rates[i].time+=2*86400;
   Check("SWEEP native bar distance ignores weekend duration",ICTSweepClosedBarDistance(rates,145,s.ltf,
      ICTBarClose(s.ltf,rates[40].time),ICTBarClose(s.ltf,rates[130].time))==90);
   Check("SWEEP native bar distance distinguishes 91",ICTSweepClosedBarDistance(rates,145,s.ltf,
      ICTBarClose(s.ltf,rates[40].time),ICTBarClose(s.ltf,rates[131].time))==91);
   Check("SWEEP native bar distance rejects missing confirmation endpoints",ICTSweepClosedBarDistance(rates,145,s.ltf,
      ICTBarClose(s.ltf,rates[40].time)+1,ICTBarClose(s.ltf,rates[130].time))<0);
   rates[140].high=0;
   Check("SWEEP native count ignores malformed future candles",ICTSweepClosedBarDistance(rates,145,s.ltf,
      ICTBarClose(s.ltf,rates[40].time),ICTBarClose(s.ltf,rates[130].time))==90);
   rates[60].time=rates[59].time;
   Check("SWEEP native count rejects duplicate closed candles",ICTSweepClosedBarDistance(rates,145,s.ltf,
      ICTBarClose(s.ltf,rates[40].time),ICTBarClose(s.ltf,rates[130].time))<0);
   s.liquidity_events[0].pool_id="OTHER";
   Check("SWEEP non-boundary cannot borrow #1 from another pool",ICTSweepLiquidityFirstIndex(s,s.liquidity_events[1])<0);
   s.liquidity_events[0].pool_id="MINOR_HIGH"; s.liquidity_events[0].side=-1;
   Check("SWEEP non-boundary cannot borrow opposite-side #1",ICTSweepLiquidityFirstIndex(s,s.liquidity_events[1])<0);
   s.liquidity_events[0].side=1; s.liquidity_events[0].event_tf=PERIOD_H1;
   Check("SWEEP non-boundary cannot borrow higher-TF #1",ICTSweepLiquidityFirstIndex(s,s.liquidity_events[1])<0);
   s.liquidity_events[0].event_tf=PERIOD_M5; s.liquidity_events[0].type=IR_EVENT_FALSE_BREAKOUT;
   Check("SWEEP false breakout cannot masquerade as first sweep",ICTSweepLiquidityFirstIndex(s,s.liquidity_events[1])<0);
  }

void RunICTSweepHistoryFixtures()
  {
   RunICTSweepSpacingFixtures();
   RunICTSweepNativeDisplayFixtures();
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
   SICTSweepHistoryEvent higher[]; ArrayResize(higher,2);
   // Construct independent context records: the C# adapter uses classes,
   // while MQL structure assignment copies values.
   for(int i=0;i<2;i++)
     {
      ZeroMemory(higher[i]); higher[i].event.event_tf=PERIOD_H1;
      higher[i].event.wick_time=events[0].event.wick_time;
      higher[i].event.confirmed_at=events[0].event.confirmed_at+i*3600;
     }
   Check("SWEEP HISTORY HTF context excludes future reclaim",
      ICTSweepHistoryContext(events[0],higher,r[55].time)==0);
   higher[0].event.event_tf=PERIOD_M1;
   Check("SWEEP HISTORY lower TF cannot masquerade as HTF context",
      ICTSweepHistoryContext(events[0],higher,r[55].time)<0);
   Check("SWEEP HISTORY context fixtures preserve chart event",
      events[0].event.event_tf==PERIOD_M5 && higher[1].event.event_tf==PERIOD_H1 &&
      higher[1].event.confirmed_at==events[0].event.confirmed_at+3600);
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

   // The indicator must receive actual source-candle spacing in schema 5.
   s.schema=ICT_RANGE_SCHEMA; s.as_of=asof;
   for(int i=0;i<2;i++)
     {
      s.sweep_events[i].level=110; s.sweep_events[i].extreme=111; s.sweep_events[i].depth=1;
      s.sweep_events[i].event_time=r[40+i*90].time;
      s.sweep_events[i].confirmed_at=ICTBarClose(PERIOD_M5,s.sweep_events[i].event_time);
     }
   s.sweep_events[1].bars_after_previous=90;
   double numbers[]; string strings[]; SICTRangeSnapshot decoded;
   ICTRangePack(s,numbers,strings);
   Check("SWEEP bridge preserves spacing and second-sweep display gate",
      ICTRangeUnpack(numbers,strings,decoded) && decoded.sweep_event_count==2 &&
      decoded.sweep_events[0].bars_after_previous==0 && decoded.sweep_events[1].bars_after_previous==90 &&
      ICTSweepSecondWithinWindow(decoded,"pool",1,2,90));
   ArrayResize(numbers,ArraySize(numbers)-1);
   Check("SWEEP bridge rejects truncated schema payload",!ICTRangeUnpack(numbers,strings,decoded));
   s.schema=ICT_RANGE_SCHEMA-1; ICTRangePack(s,numbers,strings);
   Check("SWEEP bridge rejects previous schema",!ICTRangeUnpack(numbers,strings,decoded));
   s.schema=ICT_RANGE_SCHEMA; s.sweep_events[1].bars_after_previous=-1; ICTRangePack(s,numbers,strings);
   Check("SWEEP bridge rejects negative source-candle spacing",!ICTRangeUnpack(numbers,strings,decoded));
  }
#endif
