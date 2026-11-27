use std::{fs, io, thread, time::Duration};

fn cpu() -> io::Result<(u64,u64)> {
    let data = fs::read_to_string("/proc/stat")?;
    let line = data.lines().next().ok_or_else(|| io::Error::new(io::ErrorKind::InvalidData,"missing CPU data"))?;
    let n: Vec<u64> = line.split_whitespace().skip(1).take(8).map(|s| s.parse::<u64>().map_err(|e| io::Error::new(io::ErrorKind::InvalidData,e))).collect::<Result<_,_>>()?;
    if n.len() < 4 { return Err(io::Error::new(io::ErrorKind::InvalidData,"short CPU data")); }
    Ok((n.iter().sum(),n[3]+n.get(4).copied().unwrap_or(0)))
}
fn main() -> io::Result<()> {
    let (t0,i0)=cpu()?;
    thread::sleep(Duration::from_millis(500));
    let (t1,i1)=cpu()?;
    let total=t1.saturating_sub(t0);
    if total>0 { println!("CPU utilization: {:.1}%",100.0*(1.0-(i1.saturating_sub(i0).min(total) as f64 / total as f64))); }
    let mem=fs::read_to_string("/proc/meminfo")?;
    for line in mem.lines().filter(|l| l.starts_with("MemTotal:")||l.starts_with("MemAvailable:")) { println!("{line}"); }
    println!("Network interface counters:");
    print!("{}",fs::read_to_string("/proc/net/dev")?);
    Ok(())
}
