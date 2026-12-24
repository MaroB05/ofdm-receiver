function p = pilot_polarity(n)
%PILOT_POLARITY Pilot sign for symbol index n: 0 = SIGNAL, 1.. = DATA (eq. 25).
persistent seq
if isempty(seq)
    [~, s] = scramble_bits(zeros(127,1), ones(1,7));
    seq = 1 - 2*s;
end
p = reshape(seq(mod(n,127) + 1), size(n));
end
