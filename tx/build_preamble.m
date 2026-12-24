function [x, ref] = build_preamble()
%BUILD_PREAMBLE 160-sample STF followed by 160-sample LTF (17.3.3).
%   ref.ltfFreq (FFT bin order) and ref.ltfTime are for the receiver.
a = sqrt(13/6)*(1+1j);
S = zeros(64,1);                                                    % eq. 6
S(mod([-24 -20 -16 -12 -8 -4 4 8 12 16 20 24],64)+1) = a*[1 -1 1 -1 -1 1 -1 -1 1 1 1 1];
stf = ifft(S);

L = zeros(64,1);                                                    % eq. 8
L(mod(-26:26,64)+1) = [1 1 -1 -1 1 1 -1 1 -1 1 1 1 1 1 1 -1 -1 1 1 -1 1 -1 1 1 1 1 0 ...
                       1 -1 -1 1 1 -1 1 -1 1 -1 -1 -1 -1 -1 1 1 -1 -1 1 -1 1 -1 1 1 1 1];
ltf = ifft(L);

x = [repmat(stf(1:16),10,1); ltf(33:64); ltf; ltf];
ref.ltfFreq = L;
ref.ltfTime = ltf;
end
