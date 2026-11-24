function out=fluidVideoQueue(edges,arrival,service,buffer,initial)
%FLUIDVIDEOQUEUE Exact continuous-time fluid tail-drop queue (W12 reference).
%
% Purpose
%   Reference solution for WEEK12_PLAN exit criterion 4: the Week11 discrete
%   queue (fixedVideoQueue) adds a whole step of arrivals before serving it,
%   which overstates drops for coarse steps. Here arrivals and service are
%   continuous, so the result does not depend on any time step.
%
% Theory
%   Inside segment k the wire arrival rate lambda = arrival(k) [bit/s] and the
%   service rate mu = service(k) [bit/s] are constant, so the queue q(t) is
%   piecewise linear (buffer B, start q0, length tau):
%     lambda > mu : q rises at (lambda-mu) until B, then excess is dropped;
%                   the server is busy the whole segment: served = mu*tau.
%     lambda <= mu: q falls at (mu-lambda) until empty, then the queue stays
%                   empty and every arriving bit is served immediately:
%                   served = lambda*tau + min(q0,(mu-lambda)*tau); no drops.
%   Conservation per segment: arrived = dropped + served + (qEnd - q0).
%
% Inputs
%   edges   [s]     column, strictly increasing segment boundaries (n+1)
%   arrival [bit/s] column, wire arrival rate per segment (n)
%   service [bit/s] column, service capacity per segment (n)
%   buffer  [bit]   scalar >= 0;  initial [bit] scalar, 0 <= initial <= buffer
%
% Outputs (struct of n x 1 columns, bits unless stated)
%   queueStart_bits, arrived_bits, dropped_bits, served_bits, queueEnd_bits,
%   backlog_bit_s (integral of q over the segment), peak_bits (segment
%   maximum), overload_s (time with lambda > mu)
%
% Assumptions: one fluid accounting layer (wire bits), no packets, no
%   latency model; ASSUMED synthetic inputs (WEEK12_BENCHMARK_PRECOMMIT.md).
% Validation: tests/unit/test_fluid_video_queue.m (hand cases, conservation,
%   convergence of fixedVideoQueue to this reference).
    col(edges);col(arrival);col(service);
    require(numel(edges)==numel(arrival)+1 && numel(service)==numel(arrival));
    require(all(diff(edges)>0) && all(edges>=0) && all(arrival>=0) && all(service>=0));
    for x={buffer,initial}
        require(isa(x{1},'double')&&isreal(x{1})&&isscalar(x{1})&&isfinite(x{1})&&x{1}>=0);
    end
    require(initial<=buffer);
    n=numel(arrival); z=zeros(n,1);
    out=struct('queueStart_bits',z,'arrived_bits',z,'dropped_bits',z,'served_bits',z, ...
        'queueEnd_bits',z,'backlog_bit_s',z,'peak_bits',z,'overload_s',z);
    q=initial;
    for k=1:n
        tau=edges(k+1)-edges(k); lam=arrival(k); mu=service(k);
        if lam>mu
            % --- filling: q rises linearly until the buffer is full --------
            g=lam-mu;                       % growth rate [bit/s]
            tFull=min(tau,(buffer-q)/g);    % time to reach the buffer [s]
            qEnd=q+g*tFull;                 % = buffer if it filled
            served=mu*tau;                  % server never idles
            dropped=g*(tau-tFull);          % excess after the buffer is full
            backlog=(q+qEnd)/2*tFull+qEnd*(tau-tFull);
            peak=qEnd; over=tau;
        else
            % --- draining: q falls linearly until empty ------------------
            d=mu-lam;                       % drain rate [bit/s] (may be 0)
            if d>0, tEmpty=min(tau,q/d); else, tEmpty=tau; end
            qEnd=q-d*tEmpty;
            served=lam*tau+(q-qEnd);        % arrivals plus what left the queue
            dropped=0;
            backlog=(q+qEnd)/2*tEmpty;      % zero after the queue empties
            peak=q; over=0;
        end
        out.queueStart_bits(k)=q; out.arrived_bits(k)=lam*tau;
        out.dropped_bits(k)=dropped; out.served_bits(k)=served;
        out.queueEnd_bits(k)=qEnd; out.backlog_bit_s(k)=backlog;
        out.peak_bits(k)=peak; out.overload_s(k)=over;
        q=qEnd;
    end
end
function col(x)
    require(isa(x,'double')&&isreal(x)&&ismatrix(x)&&size(x,2)==1&&all(isfinite(x)));
end
function require(ok)
    if ~ok,error('week12:InvalidInput','Invalid finite fluid queue input.');end
end
