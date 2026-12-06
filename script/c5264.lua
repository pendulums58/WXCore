-- WXDi-P06-002 ピーピング・フューチャー (ピース)
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- あなたのレベル３のルリグ１体を対象とし、ターン終了時まで、それは以下の能力を得る。
-- 『【自】《ターン１回》：このルリグがアタックしたとき、対戦相手の手札を見て１枚選び、捨てさせる。次の対戦相手のアップフェイズに、対戦相手が《無》《無》《無》を支払わないかぎり、対戦相手のセンタールリグはアップしない。』
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return aux.DreamColors(tp)>=3 end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.SelectTarget(tp,function(x) return x:GetLevel()==3 end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,1,1,nil):GetFirst()
    if not tc then return end
    -- [まで] ターン終了時まで. 패가 없어도 뒷부분은 처리한다(FAQ 2)
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_ATTACK)
    g:SetCountLimit(1)
    g:SetReset(RESET_PHASE+PHASE_END)
    g:SetOperation(function(e2,tp2)
      local h=Duel.GetMatchingGroup(nil,tp2,0,LOCATION_HAND,nil)
      if h:GetCount()>0 then
        Duel.ConfirmCards(tp2,h)
        Duel.SendToTrash(Duel.SelectCards(tp2,h,1,1),REASON_EFFECT+REASON_DISCARD)
      end
      -- [の間] 다음 상대 업 페이즈: 업하기 직전에 《無》《無》《無》를 낼지 묻고, 내지 않으면 그 업 페이즈에 센터 루리그는 업하지 않는다
      local now=Duel.GetTurnCount()
      local e3=Effect.CreateEffect(e2:GetHandler())
      e3:SetType(EFFECT_TYPE_FIELD)
      e3:SetCode(EFFECT_NO_UP)
      e3:SetTargetRange(0,LOCATION_LRIG)
      e3:SetValue(1)
      e3:SetCondition(function() return Duel.GetTurnPlayer()~=tp2 and Duel.GetTurnCount()>now end)
      e3:SetOperation(function(e4)
        local p=1-tp2
        if Duel.CanPayEna(p,"{C}{C}{C}") and Duel.SelectYesNo(p) and Duel.PayEna(p,"{C}{C}{C}") then e4:SetLabel(1) end
      end)
      e3:SetReset(RESET_PHASE+PHASE_END,2)
      Duel.RegisterEffect(e3,tp2)
    end)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
end
