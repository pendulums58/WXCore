-- WXDi-D05-011 はんぱない★ディストラクション (ピース)
-- 【使用条件】【チーム】＜うちゅうのはじまり＞＆全員レベル１以上
-- あなたのレベル３のルリグ１体を対象とし、ターン終了時まで、それは以下の能力を得る。
-- 『【自】：このルリグがアタックしたとき、以下の２つから１つを選ぶ。この効果を対戦相手のセンタールリグのレベルと同じ回数行う。（１回ずつ行う。同じ選択肢を選んでもよい）
-- ①カードを１枚引く。②対戦相手の手札を１枚見ないで選び、捨てさせる。』
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp)
    if not Duel.IsTeam(tp,"うちゅうのはじまり") then return false end
    for x in Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):Iter() do
      if x:GetLevel()<1 then return false end
    end
    return true
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return (x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG)) and x:GetLevel()==3 end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] ターン終了時まで
    local t=Effect.CreateEffect(e:GetHandler())
    t:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    t:SetDescription(aux.Ability(id,0))
    t:SetCode(EVENT_ATTACK)
    t:SetOperation(function(e2,tp2)
      local center=Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_LRIG) end,1-tp2,LOCATION_LRIG,0,nil):GetFirst()
      for _=1,(center and center:GetLevel() or 0) do
        if Duel.SelectOption(tp2,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
          Duel.Draw(tp2,1)
        else
          local h=Duel.GetMatchingGroup(nil,1-tp2,LOCATION_HAND,0,nil)
          if h:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(tp2,h,1,1),REASON_EFFECT+REASON_DISCARD) end
        end
      end
    end)
    t:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(t)
  end)
  c:RegisterEffect(e1)
end
