-- WX26-P1-002 スカル・エンペラー
-- 以下の２つから１つを選ぶ。
-- ①対戦相手のパワー12000以下のシグニ１体を対象とし、それを手札に戻す。
-- ②対戦相手のターンの場合、対戦相手のルリグとシグニを合計２体まで対象とし、ターン終了時まで、それらは能力を失う。
-- 《リコレクトアイコン》［４枚以上］追加でターン終了時まで、あなたは「【常】：あなたが【ガード】する際、《ガードアイコン》を持つカードを１枚捨てる代わりにこの能力を失ってもよい。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    e:SetLabel(m)
    if m==0 then
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=12000 end,tp,0,LOCATION_SZONE,1,1,nil)
    elseif Duel.GetTurnPlayer()~=tp then
      Duel.SelectTarget(tp,function(x) return x:IsType(TYPE_LRIG) or x:IsSigni() end,tp,0,LOCATION_LRIG+LOCATION_ASSIST+LOCATION_SZONE,0,2,nil)
    end
  end)
  e1:SetOperation(function(e,tp)
    local m=e:GetLabel()
    if m==0 then
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsLocation(LOCATION_SZONE) then Duel.SendToHand(tc,REASON_EFFECT) end
    elseif Duel.GetTurnPlayer()~=tp then
      for tc in Duel.GetTargets():Iter() do
        if tc:IsLocation(LOCATION_LRIG+LOCATION_ASSIST+LOCATION_SZONE) then
          -- [まで] ターン終了時まで能力を失う
          local e0=Effect.CreateEffect(e:GetHandler())
          e0:SetType(EFFECT_TYPE_SINGLE)
          e0:SetCode(EFFECT_LOSE_ABILITY)
          e0:SetReset(RESET_PHASE+PHASE_END)
          tc:RegisterEffect(e0)
        end
      end
    end
    -- 《リコレクトアイコン》［４枚以上］: ルリグトラッシュのアーツ4枚以上
    if Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=4 then
      -- [の間] ターン終了時まで【ガード】代替能力を得る
      local g=Effect.CreateEffect(e:GetHandler())
      g:SetType(EFFECT_TYPE_FIELD)
      g:SetCode(EFFECT_GUARD_COST)
      g:SetTargetRange(1,0)
      g:SetLabel(GUARD_COST_LOSE_ABILITY)
      g:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(g,tp)
    end
  end)
  c:RegisterEffect(e1)
end
