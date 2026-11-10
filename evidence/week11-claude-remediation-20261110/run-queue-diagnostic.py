diagnostic={}
for case,low in [('bottleneck',1.6e6),('outage_recovery',0)]:
 runs=[]
 for div in [1,10,100]:
  dt=1/div;q=0;dropped=0;recovery=0;peak=0
  for i in range(20*div):
   service=low if 7*div<=i<12*div else 4.8e6
   total=q+3.6e6*dt;loss=max(0,total-7.2e6);inside=min(total,7.2e6);peak=max(peak,inside)
   q=max(0,inside-service*dt);dropped+=loss
   if service>3.6e6:recovery+=loss
  runs.append(dict(dt_s=dt,drop_bits=dropped,recoveryDrop_bits=recovery,peakPreService_bits=peak,endQueue_bits=q))
 continuous=max(0,(3.6e6-low)*5-7.2e6)
 expected=[6.4e6,3.16e6,2.836e6] if low else [14.4e6,11.16e6,10.836e6]
 for x,v in zip(runs,expected):assert abs(x['drop_bits']-v)<1e-5
 assert abs(runs[0]['recoveryDrop_bits']-(2e6 if low else 3.6e6))<1e-5
 diagnostic[case]=dict(discrete=runs,continuousDrop_bits=continuous,continuousDerivation='max(0,(arrival-service)*5s-buffer);initial backlog0;recovery service>arrival so no continuous recovery loss',discreteToContinuousRatio=runs[0]['drop_bits']/continuous)

import json
print(json.dumps(diagnostic,indent=2))
