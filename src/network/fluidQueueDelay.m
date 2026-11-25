function out=fluidQueueDelay(edges,accepted_bits,served_bits)
%FLUIDQUEUEDELAY First-in first-out waiting time of a fluid video queue (twin V7.2).
%
% Purpose
%   The twin's queue (fluidVideoQueue) counts bits but not time. A full
%   buffer that drops nothing can still hold seconds of video. This turns
%   the queue's per-segment accounting into the waiting time of the bits.
%
% Theory (fluid FIFO)
%   A(t) = cumulative ACCEPTED bits (arrived - dropped), S(t) = cumulative
%   served bits; both are taken linear inside each segment. The bit that is
%   the a-th to be accepted enters at tA(a) = A^-1(a) and leaves at
%   tS(a) = S^-1(a), so its waiting time is W(a) = tS(a) - tA(a).
%   W is evaluated at every segment end (a = A(edges(k+1))) and weighted by
%   the bits accepted in that segment. Bits not served by the last edge are
%   censored (left out and counted).
%   Resolution: inside a segment A and S are taken linear, so W is exact at
%   segment ends only when the rates are constant over the segment; the
%   twin's 0.1 s segments bound the error by one segment length.
%
% Inputs
%   edges          [s]   column, strictly increasing (n+1)
%   accepted_bits  [bit] column (n), >= 0
%   served_bits    [bit] column (n), >= 0, sum(served) <= sum(accepted)
% Outputs (struct)
%   delay_s        (n x 1) waiting time of the last bit accepted in each
%                  segment [s]; NaN if nothing accepted or not yet served
%   max_s, p95_s   maximum and bit-weighted 95th percentile [s] (0 if none)
%   censored_bits  accepted bits still queued at the last edge
%
% Assumptions: FIFO, no packets, queueing delay at the radio buffer only
%   (no encoder, propagation or decoder delay).
% Validation: tests/unit/test_fluid_queue_delay.m (hand cases).
    edges=edges(:); acc=accepted_bits(:); srv=served_bits(:); n=numel(acc);
    if numel(edges)~=n+1 || numel(srv)~=n || any(diff(edges)<=0) || any(acc<0) || any(srv<0)
        error('twin7:InvalidInput','Edges must increase; bits must be >= 0 and aligned.');
    end
    A=[0;cumsum(acc)]; S=[0;cumsum(srv)];
    tol=1e-6*max(1,A(end));
    if any(S>A+tol), error('twin7:InvalidInput','Served more than accepted.'); end
    out=struct('delay_s',nan(n,1),'max_s',0,'p95_s',0,'censored_bits',A(end)-S(end));
    for k=1:n
        if acc(k)<=0, continue; end
        a=A(k+1);
        if a>S(end)+tol, continue; end                          % not served yet
        j=find(S>=a-tol,1,'first');                             % S(edges(j)) >= a
        if j==1, tS=edges(1);
        else
            ds=S(j)-S(j-1);
            if ds<=0, tS=edges(j); else, tS=edges(j-1)+(a-S(j-1))/ds*(edges(j)-edges(j-1)); end
        end
        out.delay_s(k)=max(0,tS-edges(k+1));
    end
    ok=~isnan(out.delay_s);
    if any(ok)
        d=out.delay_s(ok); w=acc(ok); [d,i]=sort(d); w=w(i); c=cumsum(w)/sum(w);
        out.max_s=d(end); out.p95_s=d(find(c>=0.95,1,'first'));
    end
end
