// Optional extra pass. Never included in the shipping page or headline figures.
(() => {
  const frames = [], costs = [], defines = {}, shaders = new Map(), variants = new Map(), pending = [];
  let gl, ext, program, inside = false, frame = null, tag = 'boot';
  const old = HTMLCanvasElement.prototype.getContext;
  HTMLCanvasElement.prototype.getContext = function(type, ...args) {
    const ctx = old.call(this, type, ...args);
    if (ctx && type === 'webgl2' && this.id === 'canvas' && !gl) {
      gl = ctx;
      ext = gl.getExtension('EXT_disjoint_timer_query_webgl2');
      function hook(name, before) {
        const underlying = gl[name].bind(gl);
        gl[name] = (...params) => {
          if (before) before(...params);
          const begin = performance.now();
          const v = underlying(...params);
          const dt = performance.now() - begin;
          if (dt > 20) {
            const costly = variants.get(params[0]) || shaders.get(params[0]);
            costs.push([name, costly ? JSON.stringify(costly) : tag, Math.round(dt), Math.round(begin)]);
          }
          return v;
        };
      }
      hook('shaderSource', (s,src) => {
        const kind = ['asphalt_diff','shade_map','city_class','canopy','signal_phase','camber','scuff','blink','sitting','dash','stair_band','discard','base_color','sky_color','cloud'].filter(x => src.includes(x));
        shaders.set(s, [src.length,kind.join('-')]);
        defines[src.length] = src.split('\n').filter(l => l.startsWith('#define ')).slice(0,40);
      });
      hook('attachShader', (p,s) => {
        const r = variants.get(p)||[];
        r.push(shaders.get(s));
        variants.set(p,r);
      });
      hook('useProgram', p => {program = p;tag=JSON.stringify(variants.get(p))});
      ['drawArrays','drawElements','drawArraysInstanced','drawElementsInstanced'].forEach(name => {
        hook(name,(...p)=>{
          if (!frame) return;
          frame.draws++;
          const tris=(name.includes('Elements')?p[1]:p[2])*(name.endsWith('Instanced')?p[p.length-1]:1)/3;
          const key = tag || 'other';
          const list = frame.programs[key] || (frame.programs[key]=[0,0]);
          list[0]++; list[1]+=tris;
        })
      });
      for (const n of ['compileShader','linkProgram','getProgramParameter','getShaderParameter','getProgramInfoLog','getUniformLocation','texImage2D','bufferData','readPixels','getParameter','clientWaitSync','finish','clear','blitFramebuffer']) hook(n);
    }
    return ctx;
  };
  const raf = window.requestAnimationFrame.bind(window);
  window.requestAnimationFrame = cb => raf(t => {
    if (!gl || inside || gl.isContextLost()) return cb(t);
    inside = true;
    let query = null;
    if (ext) {
      const disjoint=gl.getParameter(ext.GPU_DISJOINT_EXT);
      while (pending.length && gl.getQueryParameter(pending[0][0], gl.QUERY_RESULT_AVAILABLE)) {
        let [q,r]=pending.shift();
        if (!disjoint) r.gpu=gl.getQueryParameter(q,gl.QUERY_RESULT)/1e6;
        gl.deleteQuery(q)
      }
      query = gl.createQuery();
      gl.beginQuery(ext.TIME_ELAPSED_EXT, query);
    }
    const start = performance.now();
    frame = {start,draws:0,programs:{}};
    try { return cb(t); } finally {
      frame.cpu = performance.now()-start;
      if (query) {
        gl.endQuery(ext.TIME_ELAPSED_EXT);
        pending.push([query,frame]);
      }
      if (frame.draws) {
        if (frames.length > 20 && frames.length % 50) delete frame.programs;
        frames.push(frame);
      }
      frame=null; inside=false;
    }
  });
  window.__report = () => ({frames, costs, defines, timer:!!ext});
})();
