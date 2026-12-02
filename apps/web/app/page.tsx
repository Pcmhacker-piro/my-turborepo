import { prisma } from "@repo/db";

export default async function Home() {
  const data = await prisma.user.findFirst();

  return (
    <div>
      {data ? (data.name ?? data.email) : "No users found"}
    </div>
  );
}
