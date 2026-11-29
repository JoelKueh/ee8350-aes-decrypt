function P = Decrypt128(C, K)
	RoundKeys = KeyExpand(K, uint8(10));
	P = Decrypt(C, RoundKeys, uint8(10));
end
