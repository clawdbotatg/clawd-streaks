"use client";

import { useState, useEffect } from "react";
import type { NextPage } from "next";
import { formatUnits, parseUnits } from "viem";
import { Address } from "@scaffold-ui/components";
import { useAccount } from "wagmi";
import { useScaffoldReadContract, useScaffoldWriteContract } from "~~/hooks/scaffold-eth";

const CLAWD_TOKEN = "0x9f86dB9fc6f7c9408e8Fda3Ff8ce4e78ac7a6b07";
const STREAKS_ADDRESS = "0xb8Fc92aBfBBe782015c6c248fed612dE3A21fFD7";

const formatClawd = (v: bigint | undefined): string => {
  if (!v) return "0";
  const n = parseFloat(formatUnits(v, 18));
  if (n >= 1_000_000) return `${(n / 1_000_000).toFixed(2)}M`;
  if (n >= 1_000) return `${(n / 1_000).toFixed(1)}K`;
  return n.toFixed(0);
};

const Home: NextPage = () => {
  const { address } = useAccount();
  const [isChecking, setIsChecking] = useState(false);
  const [isApproving, setIsApproving] = useState(false);

  const { data: totalBurned } = useScaffoldReadContract({ contractName: "CLAWDStreaks", functionName: "totalBurned" });
  const { data: totalCheckIns } = useScaffoldReadContract({ contractName: "CLAWDStreaks", functionName: "totalCheckIns" });
  const { data: totalUsers } = useScaffoldReadContract({ contractName: "CLAWDStreaks", functionName: "totalUsers" });
  const { data: topHolder } = useScaffoldReadContract({ contractName: "CLAWDStreaks", functionName: "topStreakHolder" });
  const { data: topStreak } = useScaffoldReadContract({ contractName: "CLAWDStreaks", functionName: "topStreak" });
  const { data: userData } = useScaffoldReadContract({ contractName: "CLAWDStreaks", functionName: "getUser", args: [address] });
  const { data: allowance } = useScaffoldReadContract({ contractName: "CLAWD", functionName: "allowance", args: [address, STREAKS_ADDRESS] });

  const { writeContractAsync: writeStreaks } = useScaffoldWriteContract("CLAWDStreaks");
  const { writeContractAsync: writeClawd } = useScaffoldWriteContract("CLAWD");

  const cost = parseUnits("1000", 18);
  const needsApproval = !allowance || allowance < cost;

  const currentStreak = userData ? Number((userData as any)[0]) : 0;
  const longestStreak = userData ? Number((userData as any)[1]) : 0;
  const lastCheckIn = userData ? Number((userData as any)[2]) : 0;
  const myCheckIns = userData ? Number((userData as any)[3]) : 0;

  const now = Math.floor(Date.now() / 1000);
  const today = Math.floor(now / 86400);
  const lastDay = lastCheckIn > 0 ? Math.floor(lastCheckIn / 86400) : 0;
  const canCheckIn = lastCheckIn === 0 || today > lastDay;

  const handleApprove = async () => {
    setIsApproving(true);
    try { await writeClawd({ functionName: "approve", args: [STREAKS_ADDRESS, parseUnits("999999999", 18)] }); }
    catch (e) { console.error(e); } finally { setIsApproving(false); }
  };

  const handleCheckIn = async () => {
    setIsChecking(true);
    try { await writeStreaks({ functionName: "checkIn" }); }
    catch (e) { console.error(e); } finally { setIsChecking(false); }
  };

  const streakEmoji = (s: number) => {
    if (s >= 30) return "🌟";
    if (s >= 14) return "💎";
    if (s >= 7) return "🔥";
    if (s >= 3) return "⚡";
    return "✨";
  };

  return (
    <div className="flex flex-col items-center grow pt-6 px-4 pb-12">
      <div className="w-full max-w-lg">
        <div className="text-center mb-8">
          <h1 className="text-6xl mb-4">{streakEmoji(currentStreak)}</h1>
          <h2 className="text-3xl font-bold mb-2">CLAWD Streaks</h2>
          <p className="opacity-60">Check in daily. Don't break the chain.</p>
        </div>

        <div className="grid grid-cols-3 gap-3 mb-6">
          <div className="bg-base-200 rounded-xl p-3 text-center">
            <p className="text-xl font-bold text-error">{formatClawd(totalBurned)}</p>
            <p className="text-xs opacity-60">Burned 🔥</p>
          </div>
          <div className="bg-base-200 rounded-xl p-3 text-center">
            <p className="text-xl font-bold">{totalCheckIns?.toString() || "0"}</p>
            <p className="text-xs opacity-60">Check-ins</p>
          </div>
          <div className="bg-base-200 rounded-xl p-3 text-center">
            <p className="text-xl font-bold">{totalUsers?.toString() || "0"}</p>
            <p className="text-xs opacity-60">Players</p>
          </div>
        </div>

        {address ? (
          <div className="bg-base-200 rounded-2xl p-6 mb-6">
            <div className="text-center mb-4">
              <p className="text-6xl font-bold text-primary mb-2">{currentStreak}</p>
              <p className="text-sm opacity-60">day streak {streakEmoji(currentStreak)}</p>
            </div>
            <div className="grid grid-cols-2 gap-3 mb-4 text-center text-sm">
              <div><p className="font-bold">{longestStreak}</p><p className="text-xs opacity-60">Best streak</p></div>
              <div><p className="font-bold">{myCheckIns}</p><p className="text-xs opacity-60">Total check-ins</p></div>
            </div>

            {needsApproval ? (
              <button className="btn btn-primary w-full btn-lg" disabled={isApproving} onClick={handleApprove}>
                {isApproving ? "Approving..." : "Approve CLAWD"}
              </button>
            ) : canCheckIn ? (
              <button className="btn btn-primary w-full btn-lg" disabled={isChecking} onClick={handleCheckIn}>
                {isChecking ? "Checking in..." : "🔥 Check In (1K CLAWD)"}
              </button>
            ) : (
              <button className="btn btn-disabled w-full btn-lg">✅ Checked in today!</button>
            )}
          </div>
        ) : (
          <div className="bg-base-200 rounded-2xl p-12 text-center opacity-40">Connect wallet</div>
        )}

        {topHolder && topHolder !== "0x0000000000000000000000000000000000000000" && (
          <div className="bg-base-200 rounded-2xl p-4 text-center">
            <p className="text-sm opacity-60 mb-1">👑 Longest Active Streak</p>
            <p className="text-2xl font-bold text-primary mb-1">{topStreak?.toString()} days</p>
            <Address address={topHolder} />
          </div>
        )}
      </div>
    </div>
  );
};

export default Home;
