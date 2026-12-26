function run_length_check()
%RUN_LENGTH_CHECK Packets that fail when the length is read from SIGNAL and
%   when it is given, as in run_ber. Same packets and noise, 200 per SNR.
o1=rx_config(); ch=default_config().ch; ch.fading='none'; ch.cfoHz=100e3;
for snr=[1 2 3 4 5]
 ch.snrdB=snr; a=0;b=0;w=0;
 for k=1:200
  st=RandStream('mt19937ar','Seed',1000+k); p=uint8(randi(st,[0 255],200,1)); [x,tx]=tx_packet(p,[1 0 1 1 1 0 1]); r=apply_channel(x,ch,k);
  [~,c1,i1]=ofdm_receive(r,o1); o2=o1; o2.knownLength=numel(tx.psdu); [~,c2]=ofdm_receive(r,o2);
  a=a+~c1; b=b+~c2; w=w+(isempty(i1.data)||~isequal(i1.data.length,numel(tx.psdu)));
 end
 fprintf('%d dB: failed reading SIGNAL %d, length given %d, wrong or missing length %d of 200\n',snr,a,b,w);
end
end
