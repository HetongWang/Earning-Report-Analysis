(async () => {
  const MID = 429633539;
  const seasons = [
    { name: 'dcb', title: '读财报', season_id: 3995343, expected: 48 },
    { name: 'pxpf', title: '评星评分', season_id: 5029293, expected: 52 },
  ];
  const out = {};
  for (const s of seasons) {
    const list = [];
    let page = 1;
    while (true) {
      const url = `https://api.bilibili.com/x/polymer/web-space/seasons_archives_list?mid=${MID}&season_id=${s.season_id}&sort_reverse=false&page_num=${page}&page_size=30`;
      const r = await fetch(url, { credentials: 'include' }).then(x => x.json());
      const arcs = r?.data?.archives || [];
      for (const a of arcs) list.push({ bvid: a.bvid, aid: a.aid, title: a.title, duration: a.duration, pubdate: a.pubdate });
      if (arcs.length < 30) break;
      page++;
      if (page > 10) break;
    }
    out[s.name] = { title: s.title, season_id: s.season_id, expected: s.expected, count: list.length, items: list };
  }
  return JSON.stringify(out);
})()