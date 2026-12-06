-- WXDi-P14-005 カオス！chaos！混沌！
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- 以下の３つから２つまで選ぶ。
-- ①あなたのトラッシュからあなたのセンタールリグと共通する色を持つシグニを３枚まで対象とし、それらを手札に加える。
-- ②対戦相手のシグニを２体まで対象とし、ターン終了時まで、それらのパワーをそれぞれ－10000する。
-- ③対戦相手はデッキの上からカードを１０枚トラッシュに置く。次の対戦相手のメインフェイズとアタックフェイズの間、対戦相手のトラッシュにあるカードは対戦相手の効果によって他の領域に移動しない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return aux.DreamColors(tp)>=3 end)
  e1:SetDeclare(function(e,tp)
    local m=0
    for _,i in ipairs(Duel.SelectModes(tp,1,2,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))) do m=m|(1<<i) end
    e:SetLabel(m)
  end)
  e1:SetOperation(function(e,tp)
    local m=e:GetLabel()
    if m&1~=0 then
      local col=aux.CenterColor(tp)
      local g=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetColor()&col~=0 end,tp,LOCATION_TRASH,0,0,3,nil)
      g=g:Filter(function(x) return x:IsRelateToEffect(e) end,nil)
      if g:GetCount()>0 then Duel.SendToHand(g) end
    end
    -- 같은 시그니를 두 번 고를 수 없다(FAQ 1)
    if m&2~=0 then
      for x in Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,2,nil):Iter() do
        if x:IsRelateToEffect(e) then aux.AddPower(e,x,-10000) end  -- [まで] ターン終了時まで
      end
    end
    -- 리프레시(룰)·스펠 사용 절차(룰)의 이동은 막지 않는다(FAQ 2·3)
    if m&4~=0 then
      local g=Duel.GetDecktopGroup(1-tp,10)
      if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
      local now=Duel.GetTurnCount()
      -- [の間] 다음 상대 메인 페이즈와 어택 페이즈 동안 상대 트래시의 카드
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_FIELD)
      e1:SetCode(EFFECT_NO_MOVE)
      e1:SetTargetRange(0,LOCATION_TRASH)
      e1:SetCondition(function()
        local ph=Duel.GetPhase()
        return Duel.GetTurnCount()==now+1 and (ph==PHASE_MAIN or ph==PHASE_ATTACK)
      end)
      e1:SetValue(function(e2,x,to_loc,reason,rp) return reason&REASON_EFFECT~=0 and rp==1-tp end)
      e1:SetReset(RESET_PHASE+PHASE_END,2)
      Duel.RegisterEffect(e1,tp)
    end
  end)
  c:RegisterEffect(e1)
end
